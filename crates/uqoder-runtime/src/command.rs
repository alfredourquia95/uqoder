use std::env;
use std::io;

pub(crate) fn parse_command(command: Option<&str>) -> io::Result<Vec<String>> {
    let command = match command {
        Some(command) => command.to_owned(),
        None => default_shell(),
    };
    let arguments = shell_words::split(&command).map_err(|error| {
        io::Error::new(
            io::ErrorKind::InvalidInput,
            format!("invalid shell command: {error}"),
        )
    })?;
    if arguments.is_empty() {
        return Err(io::Error::new(
            io::ErrorKind::InvalidInput,
            "terminal command is empty",
        ));
    }
    Ok(arguments)
}

fn default_shell() -> String {
    let uqoder_shell = env::var("UQODER_SHELL")
        .ok()
        .filter(|value| !value.trim().is_empty());

    #[cfg(target_os = "android")]
    {
        uqoder_shell.unwrap_or_else(|| "/system/bin/sh".to_owned())
    }

    #[cfg(not(target_os = "android"))]
    {
        let shell = env::var("SHELL")
            .ok()
            .filter(|value| !value.trim().is_empty());
        default_shell_from(uqoder_shell, shell)
    }
}

#[cfg(not(target_os = "android"))]
fn default_shell_from(uqoder_shell: Option<String>, shell: Option<String>) -> String {
    uqoder_shell
        .or(shell)
        .unwrap_or_else(|| "/bin/sh".to_owned())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_program_and_arguments_without_a_shell_launcher() {
        let arguments = parse_command(Some("printf 'hola mundo' \"uqoder runtime\"")).unwrap();
        assert_eq!(arguments, ["printf", "hola mundo", "uqoder runtime"]);
    }

    #[test]
    fn rejects_empty_or_unterminated_commands() {
        for command in ["", "  ", "'unterminated"] {
            assert_eq!(
                parse_command(Some(command)).unwrap_err().kind(),
                io::ErrorKind::InvalidInput
            );
        }
    }

    #[cfg(not(target_os = "android"))]
    #[test]
    fn default_shell_uses_uqoder_then_shell_then_posix_fallback() {
        assert_eq!(
            default_shell_from(Some("/bin/bash -l".to_owned()), Some("/bin/zsh".to_owned())),
            "/bin/bash -l"
        );
        assert_eq!(
            default_shell_from(None, Some("/bin/zsh".to_owned())),
            "/bin/zsh"
        );
        assert_eq!(default_shell_from(None, None), "/bin/sh");
    }
}
