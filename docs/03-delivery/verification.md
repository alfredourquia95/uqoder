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

## Android native build (v0.1.1) — CI en GitHub Actions

La compilación de `libuqoder_ffi.so` se realiza en **GitHub Actions**
(`.github/workflows/android.yml`) sobre ubuntu-latest (x86_64), donde
el NDK funciona sin limitaciones de host.

**Pipeline**:
1. Setup Rust con target `aarch64-linux-android` + caché de cargo.
2. Setup Android SDK + NDK 28.2.13676358.
3. `cargo build --release --target aarch64-linux-android -p uqoder-ffi`
   con el linker del NDK (`aarch64-linux-android21-clang`).
4. Copia `libuqoder_ffi.so` a `jniLibs/arm64-v8a/`.
5. Setup Flutter (stable) + caché.
6. `flutter build apk --debug`.
7. Upload APK como artifact (`uqoder-debug-arm64`, 14 días).

**Optimizaciones de velocidad**: solo arm64-v8a (un target), caché de
Rust y Flutter, sin tests en CI, APK debug (más rápido que release).

**Por qué CI y no local**: el entorno de desarrollo local es aarch64
pero el NDK solo incluye binarios para host linux-x86_64. GitHub
Actions provee x86_64 de forma nativa.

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
