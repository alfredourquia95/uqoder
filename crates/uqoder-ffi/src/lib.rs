use std::panic::{AssertUnwindSafe, catch_unwind};
use std::slice;
use std::str;

use uqoder_core::Document;

const OK: i32 = 0;
const NULL_POINTER: i32 = 1;
const INVALID_UTF8: i32 = 2;
const INVALID_EDIT: i32 = 3;
const PANIC: i32 = 4;

/// Opaque document handle. A handle must be used by one caller at a time.
pub struct UqoderDocument {
    document: Document,
}

#[unsafe(no_mangle)]
pub extern "C" fn uqoder_abi_version() -> u32 {
    1
}

#[unsafe(no_mangle)]
pub extern "C" fn uqoder_document_new() -> *mut UqoderDocument {
    Box::into_raw(Box::new(UqoderDocument {
        document: Document::new(),
    }))
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_document_from_utf8(
    pointer: *const u8,
    length: usize,
) -> *mut UqoderDocument {
    let bytes = match unsafe { bytes_from_raw(pointer, length) } {
        Ok(bytes) => bytes,
        Err(_) => return std::ptr::null_mut(),
    };
    let text = match str::from_utf8(bytes) {
        Ok(text) => text,
        Err(_) => return std::ptr::null_mut(),
    };
    Box::into_raw(Box::new(UqoderDocument {
        document: Document::from_text(text),
    }))
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_document_free(document: *mut UqoderDocument) {
    if !document.is_null() {
        drop(unsafe { Box::from_raw(document) });
    }
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_document_len_bytes(document: *const UqoderDocument) -> usize {
    unsafe { document.as_ref() }
        .map(|document| document.document.len_bytes())
        .unwrap_or(0)
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_document_len_lines(document: *const UqoderDocument) -> usize {
    unsafe { document.as_ref() }
        .map(|document| document.document.len_lines())
        .unwrap_or(0)
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_document_revision(document: *const UqoderDocument) -> u64 {
    unsafe { document.as_ref() }
        .map(|document| document.document.revision())
        .unwrap_or(0)
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_document_is_dirty(document: *const UqoderDocument) -> u8 {
    unsafe { document.as_ref() }
        .map(|document| u8::from(document.document.is_dirty()))
        .unwrap_or(0)
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_document_mark_saved(document: *mut UqoderDocument) -> i32 {
    match unsafe { document.as_mut() } {
        Some(document) => {
            document.document.mark_saved();
            OK
        }
        None => NULL_POINTER,
    }
}

/// Replaces a UTF-8 byte range. The returned status is 0 on success.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_document_replace(
    document: *mut UqoderDocument,
    start: usize,
    end: usize,
    text: *const u8,
    length: usize,
) -> i32 {
    let result = catch_unwind(AssertUnwindSafe(|| {
        let document = unsafe { document.as_mut() }.ok_or(NULL_POINTER)?;
        let bytes = unsafe { bytes_from_raw(text, length) }?;
        let text = str::from_utf8(bytes).map_err(|_| INVALID_UTF8)?;
        document
            .document
            .replace(start..end, text)
            .map_err(|_| INVALID_EDIT)
    }));
    match result {
        Ok(Ok(_)) => OK,
        Ok(Err(status)) => status,
        Err(_) => PANIC,
    }
}

/// Returns an owned UTF-8 buffer. Call `uqoder_document_string_free` exactly once.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_document_text(
    document: *const UqoderDocument,
    output_length: *mut usize,
) -> *mut u8 {
    if output_length.is_null() {
        return std::ptr::null_mut();
    }
    unsafe { *output_length = 0 };
    let Some(document) = (unsafe { document.as_ref() }) else {
        return std::ptr::null_mut();
    };
    let bytes = document.document.text().into_bytes().into_boxed_slice();
    let length = bytes.len();
    if length == 0 {
        return std::ptr::null_mut();
    }
    let pointer = Box::into_raw(bytes) as *mut u8;
    unsafe { *output_length = length };
    pointer
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn uqoder_document_string_free(pointer: *mut u8, length: usize) {
    if !pointer.is_null() {
        let slice = unsafe { slice::from_raw_parts_mut(pointer, length) };
        drop(unsafe { Box::from_raw(slice) });
    }
}

unsafe fn bytes_from_raw<'a>(pointer: *const u8, length: usize) -> Result<&'a [u8], i32> {
    if pointer.is_null() {
        if length == 0 {
            return Ok(&[]);
        }
        return Err(NULL_POINTER);
    }
    Ok(unsafe { slice::from_raw_parts(pointer, length) })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ffi_round_trip_preserves_unicode() {
        let input = "fn main() { println!(\"🦀\"); }";
        let document = unsafe { uqoder_document_from_utf8(input.as_ptr(), input.len()) };
        assert!(!document.is_null());
        let replacement = "🦀 Rust";
        let status = unsafe {
            uqoder_document_replace(document, 0, 2, replacement.as_ptr(), replacement.len())
        };
        assert_eq!(status, OK);
        let mut length = 0;
        let output = unsafe { uqoder_document_text(document, &mut length) };
        let bytes = unsafe { slice::from_raw_parts(output, length) };
        assert_eq!(
            str::from_utf8(bytes).unwrap(),
            "🦀 Rust main() { println!(\"🦀\"); }"
        );
        unsafe {
            uqoder_document_string_free(output, length);
            uqoder_document_free(document);
        }
    }

    #[test]
    fn ffi_rejects_invalid_utf8_and_bad_ranges() {
        let document = uqoder_document_new();
        let invalid = [0xff_u8];
        assert_eq!(
            unsafe { uqoder_document_replace(document, 0, 0, invalid.as_ptr(), 1) },
            INVALID_UTF8
        );
        let text = "🦀";
        assert_eq!(
            unsafe { uqoder_document_replace(document, 0, 0, text.as_ptr(), text.len()) },
            OK
        );
        assert_eq!(
            unsafe { uqoder_document_replace(document, 1, 1, text.as_ptr(), text.len()) },
            INVALID_EDIT
        );
        unsafe { uqoder_document_free(document) };
    }
}
