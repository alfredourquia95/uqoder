# Architecture overview — uqoder

```
┌──────────────────────── Flutter (app/) ─────────────────────────┐
│  WorkbenchPage (UI)                                               │
│  WorkbenchController (state: tabs, explorer, save)                │
│  DocumentBackend interface                                        │
│   ├─ NativeDocumentBackend ──dart:ffi──▶ libuqoder_ffi            │
│   └─ MemoryDocumentBackend (explicit fallback)                    │
└───────────────────────────────┬───────────────────────────────────┘
                                │ stable C ABI (catch_unwind, owned buffers)
┌───────────────────────────────▼───────────────────────────────────┐
│  crates/uqoder-ffi   C ABI: lifecycle, text, replace, revision,   │
│                      dirty, mark_saved, string_free                │
│  crates/uqoder-core  Document (Ropey, UTF-8 byte offsets,         │
│                      revision/dirty, Unicode-boundary checks)     │
│                      Workspace scanner                             │
└────────────────────────────────────────────────────────────────────┘
```

## Why this split

- The document model is the heart of an IDE. Doing it in Rust with Ropey
  gives rope-based editing, UTF-8 byte offsets (matching LSP positions)
  and cheap revision tracking — all unit-testable without a UI.
- Flutter stays a thin, reactive shell: `ListenableBuilder` +
  `ChangeNotifier`, no provider framework in v0.1.
- The C ABI is the only boundary; it is small, versioned by symbol set,
  panic-safe (`catch_unwind`) and ownership-explicit
  (`uqoder_document_string_free`).

## FFI contract (crates/uqoder-ffi)

| Symbol | Purpose |
| --- | --- |
| `uqoder_document_from_utf8` | create from UTF-8 bytes |
| `uqoder_document_free` | destroy |
| `uqoder_document_len_bytes` / `len_lines` | metrics |
| `uqoder_document_revision` / `is_dirty` | state |
| `uqoder_document_replace` | replace byte range `[start, end)` |
| `uqoder_document_text` | copy out full text (caller frees) |
| `uqoder_document_string_free` | free a returned buffer |
| `uqoder_document_mark_saved` | clear dirty flag |

Status codes: `OK=0, NULL_POINTER=1, INVALID_UTF8=2, INVALID_EDIT=3,
PANIC=4`.

## Data flow on edit

`TextField` → `TextEditingController` → `EditorDocument.onTextChanged` →
`DocumentBackend.replaceAll` → (FFI) `uqoder_document_replace` →
revision++ / dirty=true → `notifyListeners` → UI rebuilds (tab dot,
status bar).

## Planned layers (not in v0.1)

- `uqoder-lsp`: LSP client over stdio (rust-analyzer), exposed to Flutter
  through the same C-ABI pattern.
- `uqoder-term`: PTY/VT terminal backend (j-code's proot approach is the
  reference; see `docs/02-reverse-engineering/jcode-audit.md`).
- `uqoder-vfs`: virtual file system so proot/embedded-Linux paths map
  cleanly onto host storage.
