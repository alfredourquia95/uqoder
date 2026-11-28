use std::panic::{AssertUnwindSafe, catch_unwind};
use std::ptr;
use std::slice;
use std::str;

use uqoder_runtime::TerminalSession;

/// Operación correcta.
pub const UQODER_STATUS_OK: i32 = 0;
/// Un puntero obligatorio era nulo, o una longitud no cero tenía un puntero de datos nulo.
pub const UQODER_STATUS_NULL_POINTER: i32 = -1;
/// Un texto de entrada no era UTF-8 válido.
pub const UQODER_STATUS_INVALID_UTF8: i32 = -2;
/// Una longitud, tamaño, comando u otro argumento no era válido.
pub const UQODER_STATUS_INVALID_ARGUMENT: i32 = -3;
/// El sistema operativo o el PTY devolvieron un error de E/S.
pub const UQODER_STATUS_IO_ERROR: i32 = -4;
/// La sesión ya estaba cerrada.
pub const UQODER_STATUS_CLOSED: i32 = -5;
/// Rust entró en pánico; el pánico quedó contenido en la frontera C.
pub const UQODER_STATUS_PANIC: i32 = -6;

/// Sesión de terminal opaca. No la liberes mientras otra llamada la esté usando.
pub struct UqoderSession {
    session: TerminalSession,
}

struct OpenFailure {
    status: i32,
    message: String,
}

impl OpenFailure {
    fn new(status: i32, message: impl Into<String>) -> Self {
        Self {
            status,
            message: message.into(),
        }
    }

    fn description(&self) -> String {
        format!("{} ({})", self.message, self.status)
    }
}

/// Abre una sesión PTY. `cwd` es obligatorio y en UTF-8; un `command` nulo con
/// longitud cero selecciona el shell predeterminado. El texto es ptr+len y no
/// termina en NUL.
///
/// Si falla, devuelve null y escribe un diagnóstico en UTF-8 en `error_buffer`,
/// truncándolo si hace falta. `error_length`, cuando no es nulo, recibe el
/// número de bytes escritos. El búfer de error es opcional cuando su longitud
/// es 0.
///
/// # Safety
/// Todo puntero no nulo debe ser válido para la longitud indicada. `command`
/// puede ser nulo solo cuando `command_length` es cero. El handle devuelto debe
/// liberarse exactamente una vez con `uqoder_session_free`.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_session_open(
    cwd: *const u8,
    cwd_length: usize,
    command: *const u8,
    command_length: usize,
    rows: u16,
    cols: u16,
    error_buffer: *mut u8,
    error_buffer_length: usize,
    error_length: *mut usize,
) -> *mut UqoderSession {
    let result = catch_unwind(AssertUnwindSafe(|| {
        if !error_length.is_null() {
            unsafe { *error_length = 0 };
        }
        if error_buffer_length > isize::MAX as usize
            || (error_buffer.is_null() && error_buffer_length != 0)
        {
            return ptr::null_mut();
        }

        match unsafe { open_session(cwd, cwd_length, command, command_length, rows, cols) } {
            Ok(session) => Box::into_raw(Box::new(UqoderSession { session })),
            Err(error) => {
                unsafe {
                    write_open_error(&error, error_buffer, error_buffer_length, error_length);
                }
                ptr::null_mut()
            }
        }
    }));

    result.unwrap_or_else(|_| {
        let error = OpenFailure::new(UQODER_STATUS_PANIC, "pánico al abrir la sesión PTY");
        unsafe { write_open_error(&error, error_buffer, error_buffer_length, error_length) };
        ptr::null_mut()
    })
}

/// Escribe bytes en la entrada del terminal de la sesión. Devuelve un código de estado.
///
/// # Safety
/// `session` debe ser un handle vivo. `bytes` debe ser válido para `length`
/// bytes; puede ser nulo solo cuando `length` es cero.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_session_write(
    session: *const UqoderSession,
    bytes: *const u8,
    length: usize,
) -> i32 {
    status_from_catch(catch_unwind(AssertUnwindSafe(|| {
        let session = unsafe { session.as_ref() }.ok_or(UQODER_STATUS_NULL_POINTER)?;
        let bytes = unsafe { input_bytes(bytes, length) }?;
        session
            .session
            .write_all(bytes)
            .map_err(|error| status_from_io(&error))
    })))
}

/// Drena la salida disponible hacia `output` sin esperar a más bytes.
/// Devuelve el número de bytes (incluido cero) o un código de estado negativo.
///
/// # Safety
/// `session` debe ser un handle vivo. `output` debe ser válido para escrituras
/// de `output_length` bytes; puede ser nulo solo cuando `output_length` es cero.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_session_read(
    session: *const UqoderSession,
    output: *mut u8,
    output_length: usize,
) -> isize {
    match catch_unwind(AssertUnwindSafe(|| {
        let session = unsafe { session.as_ref() }.ok_or(UQODER_STATUS_NULL_POINTER)?;
        let output = unsafe { output_bytes(output, output_length) }?;
        session
            .session
            .read(output)
            .map_err(|error| status_from_io(&error))
    })) {
        Ok(Ok(count)) => count as isize,
        Ok(Err(status)) => status as isize,
        Err(_) => UQODER_STATUS_PANIC as isize,
    }
}

/// Cambia el tamaño del PTY. Devuelve un código de estado.
///
/// # Safety
/// `session` debe ser un handle vivo.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_session_resize(
    session: *const UqoderSession,
    rows: u16,
    cols: u16,
) -> i32 {
    status_from_catch(catch_unwind(AssertUnwindSafe(|| {
        let session = unsafe { session.as_ref() }.ok_or(UQODER_STATUS_NULL_POINTER)?;
        session
            .session
            .resize(rows, cols)
            .map_err(|error| status_from_io(&error))
    })))
}

/// Devuelve 1 mientras el hijo siga vivo, 0 tras salir o cerrar, o un estado negativo.
///
/// # Safety
/// `session` debe ser un handle vivo.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_session_is_alive(session: *const UqoderSession) -> i32 {
    match catch_unwind(AssertUnwindSafe(|| {
        let session = unsafe { session.as_ref() }.ok_or(UQODER_STATUS_NULL_POINTER)?;
        session
            .session
            .is_alive()
            .map(i32::from)
            .map_err(|error| status_from_io(&error))
    })) {
        Ok(Ok(alive)) => alive,
        Ok(Err(status)) => status,
        Err(_) => UQODER_STATUS_PANIC,
    }
}

/// Mata/recoge al hijo si hace falta y cierra el PTY. Idempotente.
/// El handle sigue siendo válido hasta `uqoder_session_free`. Devuelve un código de estado.
///
/// # Safety
/// `session` debe ser un handle vivo.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_session_close(session: *const UqoderSession) -> i32 {
    status_from_catch(catch_unwind(AssertUnwindSafe(|| {
        let session = unsafe { session.as_ref() }.ok_or(UQODER_STATUS_NULL_POINTER)?;
        session
            .session
            .close()
            .map_err(|error| status_from_io(&error))
    })))
}

/// Cierra y libera una sesión. Se acepta null. No la llames dos veces para el
/// mismo handle no nulo, ni a la vez que otra operación sobre ese handle.
///
/// # Safety
/// `session` debe ser null o un handle vivo devuelto por `uqoder_session_open`.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_session_free(session: *mut UqoderSession) {
    let _ = catch_unwind(AssertUnwindSafe(|| {
        if !session.is_null() {
            drop(unsafe { Box::from_raw(session) });
        }
    }));
}

unsafe fn open_session(
    cwd: *const u8,
    cwd_length: usize,
    command: *const u8,
    command_length: usize,
    rows: u16,
    cols: u16,
) -> Result<TerminalSession, OpenFailure> {
    if cwd.is_null() {
        return Err(OpenFailure::new(
            UQODER_STATUS_NULL_POINTER,
            "cwd no debe ser nulo",
        ));
    }
    let cwd = unsafe { input_bytes(cwd, cwd_length) }
        .map_err(|status| OpenFailure::new(status, "búfer de cwd no válido"))?;
    if cwd.is_empty() {
        return Err(OpenFailure::new(
            UQODER_STATUS_INVALID_ARGUMENT,
            "cwd no debe estar vacío",
        ));
    }
    let cwd = str::from_utf8(cwd)
        .map_err(|_| OpenFailure::new(UQODER_STATUS_INVALID_UTF8, "cwd no es UTF-8"))?;

    let command =
        if command.is_null() && command_length == 0 {
            None
        } else {
            let command = unsafe { input_bytes(command, command_length) }
                .map_err(|status| OpenFailure::new(status, "búfer de comando no válido"))?;
            Some(str::from_utf8(command).map_err(|_| {
                OpenFailure::new(UQODER_STATUS_INVALID_UTF8, "el comando no es UTF-8")
            })?)
        };

    TerminalSession::spawn(cwd, command, rows, cols).map_err(|error| {
        OpenFailure::new(
            status_from_io(&error),
            format!("no se pudo abrir la sesión PTY: {error}"),
        )
    })
}

unsafe fn input_bytes<'a>(pointer: *const u8, length: usize) -> Result<&'a [u8], i32> {
    if length > isize::MAX as usize {
        return Err(UQODER_STATUS_INVALID_ARGUMENT);
    }
    if pointer.is_null() {
        return if length == 0 {
            Ok(&[])
        } else {
            Err(UQODER_STATUS_NULL_POINTER)
        };
    }
    Ok(unsafe { slice::from_raw_parts(pointer, length) })
}

unsafe fn output_bytes<'a>(pointer: *mut u8, length: usize) -> Result<&'a mut [u8], i32> {
    if length > isize::MAX as usize {
        return Err(UQODER_STATUS_INVALID_ARGUMENT);
    }
    if pointer.is_null() {
        return if length == 0 {
            Ok(&mut [])
        } else {
            Err(UQODER_STATUS_NULL_POINTER)
        };
    }
    Ok(unsafe { slice::from_raw_parts_mut(pointer, length) })
}

unsafe fn write_open_error(
    error: &OpenFailure,
    buffer: *mut u8,
    capacity: usize,
    written_length: *mut usize,
) {
    if !written_length.is_null() {
        unsafe { *written_length = 0 };
    }
    if buffer.is_null() || capacity == 0 {
        return;
    }

    let message = error.description();
    let mut length = message.len().min(capacity);
    while !message.is_char_boundary(length) {
        length -= 1;
    }
    unsafe {
        ptr::copy_nonoverlapping(message.as_ptr(), buffer, length);
    }
    if !written_length.is_null() {
        unsafe { *written_length = length };
    }
}

fn status_from_catch(result: Result<Result<(), i32>, Box<dyn std::any::Any + Send>>) -> i32 {
    match result {
        Ok(Ok(())) => UQODER_STATUS_OK,
        Ok(Err(status)) => status,
        Err(_) => UQODER_STATUS_PANIC,
    }
}

fn status_from_io(error: &std::io::Error) -> i32 {
    match error.kind() {
        std::io::ErrorKind::InvalidInput => UQODER_STATUS_INVALID_ARGUMENT,
        std::io::ErrorKind::BrokenPipe => UQODER_STATUS_CLOSED,
        _ => UQODER_STATUS_IO_ERROR,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn null_session_is_rejected_by_every_operation() {
        assert_eq!(
            unsafe { uqoder_session_write(ptr::null(), ptr::null(), 0) },
            UQODER_STATUS_NULL_POINTER
        );
        assert_eq!(
            unsafe { uqoder_session_read(ptr::null(), ptr::null_mut(), 0) },
            UQODER_STATUS_NULL_POINTER as isize
        );
        assert_eq!(
            unsafe { uqoder_session_resize(ptr::null(), 24, 80) },
            UQODER_STATUS_NULL_POINTER
        );
        assert_eq!(
            unsafe { uqoder_session_is_alive(ptr::null()) },
            UQODER_STATUS_NULL_POINTER
        );
        assert_eq!(
            unsafe { uqoder_session_close(ptr::null()) },
            UQODER_STATUS_NULL_POINTER
        );
        unsafe { uqoder_session_free(ptr::null_mut()) };
    }

    #[test]
    fn open_reports_invalid_utf8_without_c_strings() {
        let cwd = b"/";
        let invalid_command = [0xff];
        let mut error = [0_u8; 128];
        let mut error_length = usize::MAX;
        let session = unsafe {
            uqoder_session_open(
                cwd.as_ptr(),
                cwd.len(),
                invalid_command.as_ptr(),
                invalid_command.len(),
                24,
                80,
                error.as_mut_ptr(),
                error.len(),
                &mut error_length,
            )
        };
        assert!(session.is_null());
        assert!(error_length > 0);
        assert!(str::from_utf8(&error[..error_length]).is_ok());
    }
}
