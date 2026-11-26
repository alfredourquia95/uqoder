# uqoder — iteration control

Single source of truth for the plan, the current slice and the evidence.
Update this file at the end of every iteration, together with
`docs/03-delivery/verification.md`.

## Ordered plan

1. [x] Audit workspace and capture the j-code-android baseline
   (HEAD `906e05d`, tag `v1.7.6`, 486 files: 292 Kotlin, 20 C/C++).
2. [x] Analyze architecture, features, UX and licensing (helper agents +
   manual audit; see `docs/02-reverse-engineering/` and
   `docs/03-delivery/licensing.md`).
3. [x] Define the uqoder architecture (Rust-first core + Flutter shell;
   ADRs in `docs/adr/`).
4. [x] Create the documentation and iteration-control system (`docs/`,
   this file, ADRs, roadmap, verification log).
5. [x] Initialize the monorepo and ship the first executable vertical slice
   (workspace listing, tabs, editing, save state, native-or-memory storage).
6. [x] Verify, record evidence and publish the advance in git
   (commit `79493e3` on `main`, pushed to `origin` over SSH).

## Current slice: v0.1 — "editable workbench"

| Capability | Status |
| --- | --- |
| Workspace explorer (list / navigate / open) | done |
| Tabs & documents (dedupe, close, active index) | done |
| Editing with revision + dirty tracking | done |
| Save (explicit path / existing path) | done |
| Document storage: Rust FFI native or Dart memory fallback | done |
| Terminal | **not implemented** (placeholder in UI) |
| LSP / diagnostics | **not implemented** |
| Output panel | **not implemented** (placeholder in UI) |
| Command palette | **not implemented** (placeholder in UI) |

## Next iterations (see docs/03-delivery/roadmap.md)

- v0.2: native FFI integration test in CI + syntax highlighting layer
- v0.3: LSP client in Rust (rust-analyzer) over stdio
- v0.4: integrated terminal (PTY) — port the proot/VT approach from j-code
- v0.5: command palette, settings, themes

## Evidence (latest run)

- `cargo fmt --all --check` → exit 0
- `cargo test --workspace` → 8 passed, 0 failed (6 core + 2 FFI)
- `flutter test` → 12 passed, 0 failed
- `flutter analyze` → 0 errors, 0 warnings (4 infos: Material import
  deprecation notices only)

Details and commands: `docs/03-delivery/verification.md`.
