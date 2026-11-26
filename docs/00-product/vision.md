# Product vision — uqoder

## What uqoder is

A mobile-and-desktop IDE, Rust-first in its core and Flutter in its shell,
reverse-engineered from j-code-android and rebuilt to be **better than
VS Code** for the workflows j-code targets: coding on a phone or tablet,
with an embedded Linux environment, a real terminal and language
intelligence.

## Principles

1. **Rust-first.** Everything that can be correct, fast and testable in
   Rust is Rust: the document model, editing engine, workspace scanning,
   (soon) LSP client and terminal backend. Flutter is the presentation
   layer and orchestrator, not the engine.
2. **One workbench, adaptive.** The same workbench adapts from phone
   (single column, bottom sheet panels) to desktop (explorer + editor +
   bottom panel + side panel), like j-code's adaptive layouts but with a
   cleaner, VS Code-inspired information architecture.
3. **Explicit over implicit.** Unimplemented features are visible as
   placeholders in the UI, never silently absent. Storage backend
   (native vs memory) is shown in the status bar.
4. **Testable core.** The Rust core has unit tests; the Flutter layer has
   controller/widget tests; FFI has integration tests.

## Target UX (vs VS Code)

- Activity-bar-free, command-driven workbench: explorer, tabs, editor,
  status bar, bottom panel — all reachable by touch and keyboard.
- Command palette (planned v0.5) as the primary command surface.
- Touch-first editing: selection handles, large tap targets, undo/redo.
- Status bar shows: backend (native/memory), cursor position, line count,
  dirty state, workspace name.

## Non-goals for v0.1

Terminal, LSP, output panel, command palette — deliberately out of the
first slice and marked as placeholders.
