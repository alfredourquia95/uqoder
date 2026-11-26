# ADR-0001: Rust-first core + Flutter shell

- **Status:** accepted (implemented in v0.1)
- **Date:** 2026-05-26

## Context

j-code-android is Kotlin/Jetpack Compose + C++/NDK: the document model,
terminal and LSP client live in Kotlin/C++ and the UI in Compose. That
works on Android but is hard to port to desktop and hard to test in
isolation.

We want one codebase for mobile **and** desktop with an interface better
than VS Code, and we want the IDE's engine to be fast and unit-testable.

## Decision

- **Rust** implements the engine: document model (`uqoder-core`), C ABI
  (`uqoder-ffi`), and later LSP/terminal/VFS crates.
- **Flutter** implements the shell: widgets, state (`ChangeNotifier`),
  and FFI bindings (`dart:ffi` + `package:ffi`).
- The boundary is a **stable C ABI**, not Rust-specific FFI, so the same
  core can later be consumed from Kotlin/Swift or a web shell.

## Consequences

- Positive: engine is testable with `cargo test` (8 tests in v0.1);
  Flutter tests never need the native lib (memory fallback); desktop and
  mobile share 100% of the engine.
- Positive: Ropey gives efficient large-file editing and UTF-8 byte
  offsets that map 1:1 to LSP positions.
- Cost: two languages to maintain; mitigated by keeping the ABI tiny and
  documented (`docs/01-architecture/overview.md`).
- Cost: native lib must be built per target; mitigated by
  `UQODER_NATIVE_LIBRARY` override and the explicit memory fallback shown
  in the status bar.
