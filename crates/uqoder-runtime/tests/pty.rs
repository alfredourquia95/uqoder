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
