# Verificación

Comandos de verificación local (idénticos a los que ejecuta el CI en
`.github/workflows/android.yml` antes de compilar el APK):

```sh
cargo fmt --all -- --check
cargo clippy --workspace --all-targets -- -D warnings
cargo test --workspace
cargo build -p uqoder-ffi

cd app
flutter pub get
flutter analyze
flutter test
```

Build del APK (requiere NDK; Gradle compila `libuqoder_ffi.so` para arm64 vía
`tool/build-android-ffi.sh`):

```sh
export ANDROID_NDK_HOME="$ANDROID_HOME/ndk/28.2.13676358"
cd app
flutter build apk --debug
# APK: app/build/app/outputs/flutter-apk/app-debug.apk
```

## Qué cubren las pruebas de v0.1

- **Arquitectura** (`test/architecture_test.dart`): reglas de dependencias
  entre capas y tokens exactos.
- **Dominio/aplicación** (`document_controller_test.dart`,
  `save_and_run_test.dart`, `terminal_controller_test.dart`): dedupe de
  pestañas, dirty, rutas fuera del root, `shellQuote`, intérprete ausente.
- **Widgets** (`workbench_layout_test.dart`, `workbench_golden_test.dart`,
  `terminal_session_survival_test.dart`): layouts 600/700/840/1200/599 dp,
  golden a 1200 dp, sesión del terminal persistente al cambiar de vista,
  pestaña o panel, aviso de descarte.
- **Nativo real** (`ffi_terminal_adapter_test.dart`): PTY real con
  `target/debug/libuqoder_ffi.so`; verifica `TERM`, `HOME`, `TMPDIR`, `LANG`
  y cierre idempotente.
- **Rust** (`crates/uqoder-runtime/tests/pty.rs`): cwd del proceso,
  backpressure de la cola acotada y pipeline `yes | head -n 100000`.

## Cachés del CI

El workflow usa cachés agresivos para acelerar la compilación: SDK/NDK de
Android, `target/` de Rust (incluye la `.so` arm64), `~/.cargo`, pub-cache +
`.dart_tool`, y Gradle (wrapper, dependencias y build incremental). Las
claves incluyen hashes de `Cargo.lock`, `pubspec.lock`, fuentes y manifests;
los `restore-keys` dan caché parcial entre commits.
