# Evidencia de verificación — v0.1

Fecha: 27 de noviembre de 2026. Los comandos se ejecutaron desde la raíz del
repositorio salvo que se indique `app/`. Entorno local: Linux ARM64, Flutter
3.50.0 / Dart 3.14.0.

## Rust y contrato nativo

```sh
cargo fmt --all -- --check                         # exit 0
cargo clippy --workspace --all-targets -- -D warnings  # exit 0
cargo test --workspace                             # exit 0
cargo check -p uqoder-ffi --target aarch64-linux-android  # exit 0
```

Resultado: **6 pruebas Rust, 0 fallos**: comando y argumentos, PTY real en el
cwd solicitado, ciclo de vida FFI y validación de entradas. La prueba de
integración Flutter atraviesa además Dart → FFI → Rust → `/bin/sh` y comprueba
su salida y salida del proceso.

## Flutter

```sh
cd app
flutter pub get       # exit 0
flutter analyze       # exit 0 — No issues found!
flutter test          # exit 0 — 15 pruebas, 0 fallos
```

Cobertura: workspace y orden de entradas, límites de archivos, traversal,
creación y guardado, apertura deduplicada y concurrente, comandos shell,
terminal, UTF-8 fragmentado/malformado, reinicio concurrente, errores nativos,
FFI real, recorrido widget móvil abrir/editar/guardar/ejecutar y navegación
adaptativa de escritorio.

## Empaquetado Linux

```sh
cd app
flutter build linux --debug  # exit 0
```

Se verificó `build/linux/arm64/debug/bundle/lib/libuqoder_ffi.so` dentro del
bundle como ELF AArch64. No hay `DISPLAY` ni `xvfb-run`; no se afirma una prueba
UI interactiva en Linux.

## Android

```sh
tool/build-android-ffi.sh  # exit 0
```

Genera `app/android/app/src/main/jniLibs/arm64-v8a/libuqoder_ffi.so`, verificado
como ELF Android AArch64. El script descubre el NDK, no escribe en su
instalación, aísla las herramientas del host y proporciona sysroot/LLD explícitos.

En ARM64 se configuró localmente el CMake 3.28 del sistema y el `rust-lld`
ejecutable para sustituir los binarios x86-64 del SDK. Con ese ajuste exclusivo
de `local.properties`/`PATH` (no versionado), `flutter build apk --debug` terminó
correctamente. El APK contiene `lib/arm64-v8a/libuqoder_ffi.so`; la biblioteca
también se compiló por separado con el mismo NDK 28.2 usado en CI.

El workflow `.github/workflows/android.yml` ejecuta formato, Clippy, pruebas
Rust, análisis y las 15 pruebas Flutter antes de `flutter build apk --debug`.

Historial CI:

- Run `46035676689` (`d3b180c`): Rust y Flutter superados; instalación del NDK
  falló con código 127 porque `sdkmanager` no estaba en `PATH`. Se corrigió el
  workflow para localizarlo en `cmdline-tools`.
- Run `46039529559` (`c6585be`): Rust, Flutter e instalación del NDK superados;
  el paso `Build APK debug` falló sin diagnóstico público suficiente.
- Run `46043840827` (`6ad11e1`): la nueva anotación identificó que Gradle recibió
  un `ANDROID_NDK_HOME` cuyo directorio no existía. Se fijó `--sdk_root`, se añadió
  verificación del directorio instalado y se exportó esa ruta comprobada al build.
  El artifact remoto sigue pendiente del siguiente run.
- Instalación en dispositivo físico: pendiente.

## Límites funcionales

Android inicia `/system/bin/sh`; no hay Alpine/proot embebido. Tampoco se afirma
LSP, Git, highlighting ni restauración de sesiones. Las pruebas usan procesos y
archivos reales; las dos pruebas widget sustituyen únicamente la sesión nativa
para observar el comando enviado.
