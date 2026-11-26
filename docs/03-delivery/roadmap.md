# Roadmap — uqoder

## v0.1 — Editable workbench (current, verified)

Workspace explorer, tabs/documents, editing with revision+dirty, save,
native-or-memory document storage. Terminal/LSP/output/palette are
explicit placeholders.

## v0.2 — Native integration & highlighting

- FFI integration test in CI: build `libuqoder_ffi`, run a Dart test with
  `UQODER_NATIVE_LIBRARY` set, assert `isNative == true`.
- Incremental range edits through the existing `replace(start, end, …)`
  ABI instead of full-text replace per keystroke.
- Syntax highlighting layer (TextSpan-based, pluggable highlighter).

## v0.3 — Language intelligence

- `uqoder-lsp` crate: LSP over stdio, rust-analyzer as the first server.
- Diagnostics into the bottom panel; go-to-definition and completion in
  the editor via byte offsets from the document model.

## v0.4 — Terminal

- `uqoder-term` crate: PTY + VT100 parser in Rust; on Android, proot-based
  embedded Linux (j-code's approach); on desktop, native PTY.
- Terminal view in the bottom panel.

## v0.5 — Command-driven UX

- Command palette (Ctrl/Cmd+Shift+P), settings store, theme picker,
  keyboard shortcuts, touch editing polish (selection handles).

## v0.6 — Desktop polish & packaging

- Linux/Windows/macOS builds via Flutter; Android APK/AAB with the Rust
  core compiled for arm64-v8a.
- Auto-update channel, crash reporting.

## Beyond

- Extensions/plugins (WASM or Rust dynamic libs), remote development
  (SSH), git integration UI.
