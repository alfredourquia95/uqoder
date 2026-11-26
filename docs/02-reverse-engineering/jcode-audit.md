# Reverse-engineering audit — j-code-android

Reference: `https://github.com/blamspotdev/j-code-android`
Baseline captured read-only at `/tmp/uqoder-jcode-reference`:
HEAD `906e05dcc800a8ecb70531600809c642e3050e3c`, latest tag `v1.7.6`,
486 files (292 Kotlin, 20 C/C++).

## What j-code does well (adopt)

- **Adaptive layout**: phone vs tablet/desktop layouts chosen at runtime —
  uqoder keeps this idea in the Flutter workbench.
- **Embedded Linux via proot** with a PTY/VT100 terminal in C++/NDK —
  the reference for uqoder's future `uqoder-term` crate.
- **Hand-written LSP client** with UTF-8 byte-offset positions — uqoder
  adopts byte offsets in the Rust document model and will use
  rust-analyzer over stdio instead of a hand-rolled protocol.
- **arm64-v8a focus** for Android — uqoder builds the Rust core for the
  same ABI plus desktop targets.

## What uqoder improves (change)

| j-code | uqoder |
| --- | --- |
| Kotlin/Compose UI + C++ NDK | Flutter UI + Rust core behind a C ABI |
| Document model in Kotlin strings | Ropey-based Rust `Document` with revision/dirty + Unicode-boundary enforcement, unit-tested |
| Hand-written LSP client | `uqoder-lsp` crate over stdio (rust-analyzer), same C-ABI exposure pattern |
| Android-only | Mobile **and** desktop from one Flutter shell |
| Implicit feature availability | Explicit placeholders for unimplemented features; backend shown in status bar |

## Feature map (j-code → uqoder)

- Explorer / file tree → workspace explorer (done in v0.1)
- Editor tabs → tabs/documents with dedupe and dirty dots (done in v0.1)
- Save → save with explicit path (done in v0.1)
- Terminal (PTY/proot) → `uqoder-term` (roadmap v0.4)
- LSP diagnostics/completion → `uqoder-lsp` (roadmap v0.3)
- Command palette → Flutter palette (roadmap v0.5)

## Method

Audit done with helper agents (architecture, UX/product, licensing) plus
manual reading of the Kotlin/C++ sources; two agent runs failed
(timeout / 503) and were replaced by manual analysis recorded here. The
reference clone is treated as strictly read-only; no j-code code is
copied — only ideas, which are re-implemented in Rust/Flutter (see
`docs/03-delivery/licensing.md`).
