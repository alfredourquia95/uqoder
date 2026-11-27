use std::collections::VecDeque;
use std::io::{self, Read, Write};
use std::path::Path;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{self, Receiver, Sender, TryRecvError};
use std::sync::{Arc, Mutex, MutexGuard};
use std::thread::{self, JoinHandle};

use portable_pty::{Child, MasterPty, PtySize, native_pty_system};

use crate::command::parse_command;

enum ReadEvent {
    Data(Vec<u8>),
    Eof,
    Error(io::Error),
}

struct ReadState {
    events: Receiver<ReadEvent>,
    pending: VecDeque<u8>,
    eof: bool,
    error: Option<io::Error>,
}

#[derive(Clone)]
struct InputError {
    kind: io::ErrorKind,
    message: String,
}

impl InputError {
    fn new(error: &io::Error) -> Self {
        Self {
            kind: error.kind(),
            message: error.to_string(),
        }
    }

    fn to_io(&self) -> io::Error {
        io::Error::new(self.kind, self.message.clone())
    }
}

struct InputState {
    sender: Option<Sender<Vec<u8>>>,
    error: Arc<Mutex<Option<InputError>>>,
}

struct ChildState {
    child: Box<dyn Child + Send + Sync>,
    exited: bool,
}

struct Workers {
    reader: Option<JoinHandle<()>>,
    writer: Option<JoinHandle<()>>,
}

/// A real process attached to a pseudo-terminal.
///
/// Reader and writer threads perform blocking OS I/O. Public input and output
/// operations only exchange bytes with their queues; `close` waits for the child
/// only after killing it.
pub struct TerminalSession {
    closed: AtomicBool,
    child: Mutex<ChildState>,
    master: Mutex<Option<Box<dyn MasterPty + Send>>>,
    input: Mutex<InputState>,
    workers: Mutex<Workers>,
    reads: Mutex<ReadState>,
}

impl TerminalSession {
    /// Starts `command` directly, without a shell launcher, in `cwd`.
    ///
    /// If `command` is `None`, `UQODER_SHELL`, the platform shell, or `SHELL`
    /// supplies the default. Command strings use shell-like quoting only for
    /// argument splitting; they are never evaluated by a shell.
    pub fn spawn(
        cwd: impl AsRef<Path>,
        command: Option<&str>,
        rows: u16,
        cols: u16,
    ) -> io::Result<Self> {
        if rows == 0 || cols == 0 {
            return Err(invalid_input("terminal rows and columns must be non-zero"));
        }
        let arguments = parse_command(command)?;
        let size = PtySize {
            rows,
            cols,
            pixel_width: 0,
            pixel_height: 0,
        };
        let pair = native_pty_system().openpty(size).map_err(pty_error)?;
        let mut reader = pair.master.try_clone_reader().map_err(pty_error)?;
        let mut writer = pair.master.take_writer().map_err(pty_error)?;

        let mut builder = portable_pty::CommandBuilder::new(&arguments[0]);
        builder.args(&arguments[1..]);
        builder.cwd(cwd.as_ref());
        let mut child = pair.slave.spawn_command(builder).map_err(pty_error)?;
        drop(pair.slave);

        let (input_sender, input_receiver) = mpsc::channel();
        let input_error = Arc::new(Mutex::new(None));
        let writer_error = Arc::clone(&input_error);
        let writer_thread = match thread::Builder::new()
            .name("uqoder-pty-writer".to_owned())
            .spawn(move || write_input(&mut writer, input_receiver, writer_error))
        {
            Ok(thread) => thread,
            Err(error) => {
                let _ = child.kill();
                let _ = child.wait();
                return Err(error);
            }
        };

        let (output_sender, output_receiver) = mpsc::channel();
        let reader_thread = match thread::Builder::new()
            .name("uqoder-pty-reader".to_owned())
            .spawn(move || read_output(&mut reader, output_sender))
        {
            Ok(thread) => thread,
            Err(error) => {
                let _ = child.kill();
                let _ = child.wait();
                return Err(error);
            }
        };

        Ok(Self {
            closed: AtomicBool::new(false),
            child: Mutex::new(ChildState {
                child,
                exited: false,
            }),
            master: Mutex::new(Some(pair.master)),
            input: Mutex::new(InputState {
                sender: Some(input_sender),
                error: input_error,
            }),
            workers: Mutex::new(Workers {
                reader: Some(reader_thread),
                writer: Some(writer_thread),
            }),
            reads: Mutex::new(ReadState {
                events: output_receiver,
                pending: VecDeque::new(),
                eof: false,
                error: None,
            }),
        })
    }

    /// Queues all bytes for the terminal input without waiting for PTY I/O.
    /// An asynchronous OS write failure is returned by subsequent writes.
    pub fn write_all(&self, bytes: &[u8]) -> io::Result<()> {
        if self.closed.load(Ordering::Acquire) {
            return Err(closed_error());
        }
        let input = lock(&self.input, "input")?;
        if let Some(error) = lock(&input.error, "input error")?.as_ref() {
            return Err(error.to_io());
        }
        input
            .sender
            .as_ref()
            .ok_or_else(closed_error)?
            .send(bytes.to_vec())
            .map_err(|_| io::Error::new(io::ErrorKind::BrokenPipe, "PTY writer is unavailable"))
    }

    /// Drains currently queued output without waiting for more.
    ///
    /// A return value of zero means that no bytes are immediately available;
    /// use `is_alive` to distinguish an idle terminal from an exited process.
    pub fn read(&self, output: &mut [u8]) -> io::Result<usize> {
        if output.is_empty() {
            return Ok(0);
        }
        let mut state = lock(&self.reads, "read state")?;
        let mut written = 0;

        while written < output.len() {
            while written < output.len() {
                let Some(byte) = state.pending.pop_front() else {
                    break;
                };
                output[written] = byte;
                written += 1;
            }
            if written == output.len() || state.eof {
                break;
            }
            if state.error.is_some() {
                if written > 0 {
                    break;
                }
                return Err(state.error.take().expect("error was just checked"));
            }

            match state.events.try_recv() {
                Ok(ReadEvent::Data(bytes)) => state.pending.extend(bytes),
                Ok(ReadEvent::Eof) | Err(TryRecvError::Disconnected) => state.eof = true,
                Ok(ReadEvent::Error(error)) => state.error = Some(error),
                Err(TryRecvError::Empty) => break,
            }
        }
        Ok(written)
    }

    pub fn resize(&self, rows: u16, cols: u16) -> io::Result<()> {
        if rows == 0 || cols == 0 {
            return Err(invalid_input("terminal rows and columns must be non-zero"));
        }
        if self.closed.load(Ordering::Acquire) {
            return Err(closed_error());
        }
        let master = lock(&self.master, "PTY master")?;
        master
            .as_ref()
            .ok_or_else(closed_error)?
            .resize(PtySize {
                rows,
                cols,
                pixel_width: 0,
                pixel_height: 0,
            })
            .map_err(pty_error)
    }

    /// Returns whether the child process has not exited yet.
    pub fn is_alive(&self) -> io::Result<bool> {
        if self.closed.load(Ordering::Acquire) {
            return Ok(false);
        }
        let mut state = lock(&self.child, "child")?;
        if state.exited {
            return Ok(false);
        }
        match state.child.try_wait()? {
            Some(_) => {
                state.exited = true;
                Ok(false)
            }
            None => Ok(true),
        }
    }

    /// Kills and reaps the process if needed, then closes the PTY. Idempotent.
    pub fn close(&self) -> io::Result<()> {
        if self.closed.swap(true, Ordering::AcqRel) {
            return Ok(());
        }

        let mut first_error = self.terminate_child().err();
        if let Err(error) = lock(&self.input, "input").map(|mut input| {
            input.sender.take();
        }) {
            record_first(&mut first_error, error);
        }
        if let Err(error) = lock(&self.master, "PTY master").map(|mut master| {
            master.take();
        }) {
            record_first(&mut first_error, error);
        }
        match lock(&self.workers, "PTY worker") {
            Ok(mut workers) => {
                join_finished(&mut workers.reader, "reader", &mut first_error);
                join_finished(&mut workers.writer, "writer", &mut first_error);
            }
            Err(error) => record_first(&mut first_error, error),
        }

        match first_error {
            Some(error) => Err(error),
            None => Ok(()),
        }
    }

    fn terminate_child(&self) -> io::Result<()> {
        let mut state = lock(&self.child, "child")?;
        if state.exited {
            return Ok(());
        }

        let mut first_error = None;
        let should_kill = match state.child.try_wait() {
            Ok(Some(_)) => {
                state.exited = true;
                false
            }
            Ok(None) => true,
            Err(error) => {
                record_first(&mut first_error, error);
                true
            }
        };
        if should_kill {
            match state.child.kill() {
                Ok(()) => match state.child.wait() {
                    Ok(_) => state.exited = true,
                    Err(error) => record_first(&mut first_error, error),
                },
                Err(error) => record_first(&mut first_error, error),
            }
        }

        match first_error {
            Some(error) => Err(error),
            None => Ok(()),
        }
    }
}

impl Drop for TerminalSession {
    fn drop(&mut self) {
        let _ = self.close();
    }
}

fn read_output(reader: &mut dyn Read, sender: Sender<ReadEvent>) {
    let mut buffer = [0_u8; 8192];
    loop {
        match reader.read(&mut buffer) {
            Ok(0) => {
                let _ = sender.send(ReadEvent::Eof);
                break;
            }
            Ok(count) => {
                if sender
                    .send(ReadEvent::Data(buffer[..count].to_vec()))
                    .is_err()
                {
                    break;
                }
            }
            Err(error) if error.kind() == io::ErrorKind::Interrupted => continue,
            Err(error) => {
                let _ = sender.send(ReadEvent::Error(error));
                break;
            }
        }
    }
}

fn write_input(
    writer: &mut dyn Write,
    receiver: Receiver<Vec<u8>>,
    error_slot: Arc<Mutex<Option<InputError>>>,
) {
    while let Ok(bytes) = receiver.recv() {
        if let Err(error) = writer.write_all(&bytes).and_then(|()| writer.flush()) {
            if let Ok(mut slot) = error_slot.lock() {
                *slot = Some(InputError::new(&error));
            }
            break;
        }
    }
}

fn join_finished(
    handle: &mut Option<JoinHandle<()>>,
    name: &str,
    first_error: &mut Option<io::Error>,
) {
    if !handle.as_ref().is_some_and(JoinHandle::is_finished) {
        return;
    }
    if let Some(thread) = handle.take() {
        if thread.join().is_err() {
            record_first(
                first_error,
                io::Error::other(format!("PTY {name} thread panicked")),
            );
        }
    }
}

fn lock<'a, T>(mutex: &'a Mutex<T>, name: &str) -> io::Result<MutexGuard<'a, T>> {
    mutex
        .lock()
        .map_err(|_| io::Error::other(format!("{name} lock is poisoned")))
}

fn pty_error(error: impl std::fmt::Display) -> io::Error {
    io::Error::other(error.to_string())
}

fn invalid_input(message: &str) -> io::Error {
    io::Error::new(io::ErrorKind::InvalidInput, message)
}

fn closed_error() -> io::Error {
    io::Error::new(io::ErrorKind::BrokenPipe, "terminal session is closed")
}

fn record_first(first_error: &mut Option<io::Error>, error: io::Error) {
    if first_error.is_none() {
        *first_error = Some(error);
    }
}
