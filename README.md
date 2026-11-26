# uqoder

**uqoder** is a Rust-first, Flutter-based IDE for mobile and desktop, reverse-engineered and re-imagined from [j-code-android](https://github.com/blamspotdev/j-code-android) with an interface designed to surpass VS Code.

## Layout

```
crates/
  uqoder-core/   # Pure-Rust document model (Ropey) + workspace scanning
  uqoder-ffi/    # Stable C ABI consumed by Flutter via dart:ffi
app/             # Flutter application (workbench UI, state, backends)
docs/            # Product, architecture, reverse-engineering and delivery docs
todo.md          # Iteration control: ordered plan, current slice, evidence
```

## Current vertical slice (v0.1)

Implemented and tested:

- Workspace explorer (list, navigate, open files)
- Tabs / documents with deduplicated opening and safe closing
- Editing with revision + dirty tracking
- Save to disk (explicit path or existing path)
- Document storage: native Rust library via FFI when available, explicit
  in-memory Dart fallback otherwise

Explicitly **not implemented yet**: terminal, LSP, output panel, command
palette (shown as placeholders in the UI).

## Quick start

```sh
# Rust core + FFI (8 tests)
cargo test --workspace

# Build the native library the Flutter app loads
cargo build -p uqoder-ffi

# Flutter app
cd app
flutter pub get
flutter test          # 12 tests
flutter analyze       # 0 errors, 0 warnings
flutter run           # desktop (linux) or attached device
```

Set `UQODER_NATIVE_LIBRARY=/abs/path/libuqoder_ffi.so` to force the native
backend; otherwise the app falls back to the in-memory backend and the status
bar says so.

See `todo.md` for the full plan and `docs/` for architecture decisions,
the j-code reverse-engineering audit, licensing notes and verification
evidence.
