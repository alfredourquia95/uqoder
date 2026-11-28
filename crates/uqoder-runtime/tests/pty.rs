#![cfg(unix)]

use std::io;
use std::thread;
use std::time::{Duration, Instant};

use uqoder_runtime::TerminalSession;

#[test]
fn interactive_shell_runs_in_the_requested_directory() -> io::Result<()> {
    let directory = tempfile::tempdir()?;
    let session = TerminalSession::spawn(directory.path(), Some("/bin/sh"), 24, 200)?;
    assert!(session.is_alive()?);
    let expected = format!("UQODER_PTY_CWD:{}", directory.path().display());

    session.write_all(b"stty -echo\nprintf 'UQODER_PTY_CWD:%s\\n' \"$PWD\"\n")?;

    let deadline = Instant::now() + Duration::from_secs(5);
    let mut output = Vec::new();
    let mut buffer = [0_u8; 1024];
    while Instant::now() < deadline {
        let count = session.read(&mut buffer)?;
        output.extend_from_slice(&buffer[..count]);
        if output
            .windows(expected.len())
            .any(|window| window == expected.as_bytes())
        {
            session.close()?;
            assert!(!session.is_alive()?);
            session.close()?;
            return Ok(());
        }
        if count == 0 {
            thread::sleep(Duration::from_millis(10));
        }
        assert!(output.len() <= 64 * 1024, "unexpectedly large PTY output");
    }

    let printable = String::from_utf8_lossy(&output);
    panic!("timed out waiting for {expected:?}; PTY output: {printable:?}");
}

/// La cola del hilo lector es ACOTADA: si el consumidor no lee, el hilo
/// lector se bloquea en `send` al llegar a `OUTPUT_QUEUE_LIMIT` eventos y el
/// proceso hijo recibe backpressure (no se acumula memoria sin control).
#[test]
fn reader_queue_applies_backpressure_when_nobody_reads() -> io::Result<()> {
    let directory = tempfile::tempdir()?;
    // `yes` produce salida infinita; sin lectura, la cola debe saturarse y
    // quedarse en el límite, no crecer para siempre.
    let session = TerminalSession::spawn(directory.path(), Some("sh -c 'exec yes'"), 24, 200)?;

    // Dejamos al hilo lector un segundo sin consumir nada.
    thread::sleep(Duration::from_millis(1000));
    let queued = session.queued_output_events();
    assert!(
        queued <= uqoder_runtime::OUTPUT_QUEUE_LIMIT,
        "la cola supera el límite: {queued} > {}",
        uqoder_runtime::OUTPUT_QUEUE_LIMIT
    );
    // Y efectivamente se saturó (hay datos pendientes de leer).
    assert!(queued > 0, "la cola debería tener eventos pendientes");

    session.close()?;
    assert!(!session.is_alive()?);
    Ok(())
}

/// Pipeline `yes | head -n 100000`: con la cola acotada y el `send` bloqueante
/// no hay interbloqueo — el proceso termina y llegan exactamente 100000 líneas.
#[test]
fn bounded_queue_completes_yes_pipe_head_pipeline() -> io::Result<()> {
    let directory = tempfile::tempdir()?;
    let session = TerminalSession::spawn(
        directory.path(),
        Some("sh -c 'yes | head -n 100000'"),
        24,
        200,
    )?;

    let deadline = Instant::now() + Duration::from_secs(30);
    let mut output = Vec::new();
    let mut buffer = [0_u8; 8192];
    loop {
        let count = session.read(&mut buffer)?;
        output.extend_from_slice(&buffer[..count]);
        if count == 0 {
            if !session.is_alive()? {
                // Última pasada para drenar lo que quede en la cola.
                loop {
                    let count = session.read(&mut buffer)?;
                    output.extend_from_slice(&buffer[..count]);
                    if count == 0 {
                        break;
                    }
                }
                break;
            }
            if Instant::now() > deadline {
                panic!("timeout esperando a que termine el pipeline");
            }
            thread::sleep(Duration::from_millis(5));
        }
    }

    let text = String::from_utf8_lossy(&output);
    let lines = text.lines().filter(|line| *line == "y").count();
    assert_eq!(
        lines,
        100_000,
        "el pipeline debe entregar exactamente 100000 líneas; salida: {} bytes",
        output.len()
    );

    session.close()?;
    Ok(())
}
