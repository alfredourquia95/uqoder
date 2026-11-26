# Licensing & provenance — uqoder

## uqoder

uqoder is a new codebase written for this project (Rust + Flutter). It is
not a fork: no source files were copied from j-code-android.

## j-code-android reference

- Repository: `https://github.com/blamspotdev/j-code-android`
- Baseline: HEAD `906e05dcc800a8ecb70531600809c642e3050e3c`, tag `v1.7.6`.
- The clone at `/tmp/uqoder-jcode-reference` is used **read-only** for
  study. Its license (see the `LICENSE` file in that repository) governs
  any of its code; because uqoder re-implements ideas rather than copying
  code, no j-code license obligations are triggered by this repository.
  If any j-code code is ever incorporated, its license terms must be
  honored and attribution added here.

## Dependencies

- Rust: `ropey` (MIT/Apache-2.0, per its crate metadata) — see
  `Cargo.lock`.
- Dart/Flutter: `ffi` (BSD-3-Clause), `path` (BSD-3-Clause), Flutter SDK
  (BSD-3-Clause) — see `app/pubspec.lock`.

## Provenance policy

- Reverse-engineering notes live in `docs/02-reverse-engineering/` and
  describe behavior and architecture, not copied code.
- Every external idea adopted is listed there with its rationale.
