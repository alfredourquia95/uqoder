# Verification evidence — v0.1

All commands run from the repository root on Linux (Flutter 3.50.0 /
Dart 3.14.0, rustc/cargo 1.100.0). Exit codes captured explicitly.

## Rust

```sh
cargo fmt --all --check   # exit 0
cargo test --workspace    # exit 0
```

Result: `6 passed` in `uqoder-core` (document edits, Unicode boundary
rejection, revision/dirty, workspace scan) + `2 passed` in `uqoder-ffi`
(FFI lifecycle/edit round-trip, invalid-edit status) = **8 passed,
0 failed**.

## Flutter

```sh
cd app
flutter pub get           # exit 0 (ffi 2.2.0, path 1.9.1)
flutter analyze           # exit 1 — 0 errors, 0 warnings,
                          # 4 infos (Material import deprecation notices only)
flutter test              # exit 0 — 12 passed, 0 failed
```

Test coverage (`app/test/workbench_controller_test.dart`): memory backend
edit/revision/dirty/line-count/dispose; controller→backend sync; save
without path throws `SavePathRequiredException`; save writes file and
clears dirty; welcome tab; new tabs; close-index adjustment; last-tab
protection; deduplicated file opening.

## Android native build (v0.1.1)

Script `tool/build-android-ffi.sh` creado para compilar `libuqoder_ffi.so`
para los tres ABIs de Android (arm64-v8a, armeabi-v7a, x86_64) usando los
linkers del NDK directamente (sin cargo-ndk, cuyo symlink está roto).

Integración Gradle: task `buildRustFFI` registrado en
`app/android/app/build.gradle.kts` que ejecuta el script antes de
`preBuild` y declara `jniLibs` como source set.

**Limitación del entorno actual**: el host es aarch64 pero el NDK
28.2.13676358 solo incluye binarios para host linux-x86_64. El linker
`lld` del NDK no se puede ejecutar (`/lib64/ld-linux-x86-64.so.2`
ausente). El script detecta esto y usa `rust-lld` de la toolchain de
Rust como fallback, pero la compilación cruzada completa no se ha
verificado en este entorno. En un host x86_64 con NDK estándar el
script debería funcionar sin modificaciones.

## Known non-blocking issues

- `flutter analyze` exits 1 only because of 4 `info`-level deprecations
  (`package:flutter/material.dart` → `material_ui` suggestion). No errors,
  no warnings. Tracked for a later Flutter SDK bump.
- No `flutter run`/build evidence yet (no display/emulator in this
  environment); native FFI integration test against the built `.so` is
  planned for v0.2 (roadmap).

## Reproduce

```sh
cargo test --workspace
cd app && flutter pub get && flutter analyze; flutter test
```
