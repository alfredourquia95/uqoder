# ADR-0002: Document model and FFI safety

- **Status:** accepted (implemented in v0.1)
- **Date:** 2026-05-26

## Context

j-code stores documents as UTF-8 text with byte offsets for LSP
positions. Edits must never split a Unicode codepoint, and the UI needs
revision/dirty state for tab indicators and save behavior.

## Decision

- `uqoder-core::Document` wraps a **Ropey** rope; all edit offsets are
  **UTF-8 byte offsets**, validated as char boundaries
  (`char_to_byte(char_index) == offset` round-trip check).
- Every mutation bumps `revision` and sets `dirty`; `mark_saved` clears
  `dirty` only.
- The FFI layer is panic-safe (`catch_unwind` → status `PANIC=4`),
  rejects null pointers (`NULL_POINTER=1`), invalid UTF-8
  (`INVALID_UTF8=2`) and invalid ranges (`INVALID_EDIT=3`).
- Returned strings are owned by Rust and released with
  `uqoder_document_string_free`; Dart never frees foreign memory.
- Flutter picks `NativeDocumentBackend` when the library loads, else
  `MemoryDocumentBackend`, and exposes which one is active (`isNative`).

## Consequences

- Positive: Unicode-safety is enforced and tested in Rust
  (`document.rs` tests), not in every UI call site.
- Positive: the same guarantees hold for any future FFI consumer.
- Cost: full-text `replaceAll` on every keystroke is O(n) per keystroke;
  acceptable for v0.1, incremental range edits are a planned
  optimization (the ABI already supports ranges).
