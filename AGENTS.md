# AGENTS.md — uqoder

Guía para agentes que trabajan en este repositorio. Resume las convenciones
vigentes; la fuente de verdad son `reglas.md` (reglas inquebrantables),
`README.md`, `docs/` y el CI en `.github/workflows/android.yml`.

## Qué es el proyecto

**uqoder** es un **IDE para Android** (teclado y ratón, experiencia tipo
laptop) alrededor de una sesión de terminal real: Flutter presenta el trabajo
y Rust posee el proceso, el PTY y su ciclo de vida. La única distribución es
el **APK** (`applicationId` `dev.uqoder.app`); no hay builds de Linux,
Windows, macOS ni web. Versión actual: **v0.1.0** (ver `vitacora.md`).

## Idioma

Todo el texto visible para el usuario, los comentarios, los mensajes de
commit y la documentación (incluido este archivo) están en **castellano**.

## Estructura e importantes rutas

```text
Cargo.toml                 # workspace Rust (edition 2024, rust 1.85, MIT)
crates/
  uqoder-runtime/          # comando, PTY (portable-pty), hilos de E/S con cola
                           # acotada (256 eventos, backpressure) y ciclo de vida
                           # src/: lib.rs, session.rs, command.rs
                           # tests/pty.rs: pruebas de PTY real
  uqoder-ffi/               # ABI C explícita y panic-safe para Flutter (cdylib+rlib)
                           # símbolos uqoder_session_* (tabla en docs/arquitectura.md)
app/
  pubspec.yaml             # Flutter 3.50 / Dart 3.14; ffi, xterm, code_forge, ...
  lib/
    main.dart              # único punto donde se inyectan los adaptadores
    domain/                # entidades + puertos (TerminalPort, WorkspacePort)
    application/           # casos de uso + controladores (sin UI)
    infrastructure/        # FfiTerminalAdapter (dart:ffi), IoWorkspaceAdapter (dart:io)
    presentation/          # design_system/ (uqoder_tokens.dart) + components/ + screens/
  test/                    # unidad, widgets, golden, arquitectura e integración con PTY real
  fonts/                   # Inter y JetBrains Mono (OFL)
  android/                 # único target de plataforma (Gradle invoca tool/build-android-ffi.sh)
tool/build-android-ffi.sh  # compila libuqoder_ffi.so arm64 con el NDK → jniLibs/arm64-v8a
docs/                      # visión, arquitectura, puertos, diseño, verificación, roadmap, licencias
examples/hello-uqoder/     # proyecto de ejemplo
reglas.md                  # reglas inquebrantables
todo.md                    # backlog vivo
vitacora.md                # registro de versiones entregadas
```

## Arquitectura (hexagonal)

Las dependencias apuntan hacia dentro; solo `app/lib/main.dart` inyecta los
adaptadores concretos:

- `presentation` solo importa `domain` + `application` (+ paquetes de UI).
  Nunca `dart:ffi`, `dart:io` ni `infrastructure`.
- `application` solo importa `domain` y paquetes explícitos.
- `infrastructure` implementa los puertos; no conoce `application` ni `presentation`.
- Estas reglas las impone `app/test/architecture_test.dart` (falla el CI si se rompen).
- Los puertos `TerminalPort` y `WorkspacePort` (`app/lib/domain/ports/`,
  contratos en `docs/puertos.md`) están **congelados**: cambiarlos es una
  decisión de arquitectura que se anota en `vitacora.md`.
- Colores, fuentes y duraciones solo en
  `app/lib/presentation/design_system/uqoder_tokens.dart`.
- Sin placeholders visibles ni fallbacks simulados: si algo no existe, se
  dice con un mensaje real.
- La ABI de `crates/` no cambia sin registrar el motivo en `vitacora.md`.
- La cola del hilo lector del PTY es acotada (256 eventos): si la app no lee,
  el proceso hijo recibe backpressure.

## Comandos de build, verificación y test

Requisitos: Rust con `rustfmt` y `clippy`, Flutter 3.50 / Dart 3.14 y, para
Android, NDK 28.2 (`28.2.13676358`).

Verificación local (idéntica a la del CI en `.github/workflows/android.yml`):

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

Ejecutar en dispositivo Android conectado (adb):

```sh
cd app
flutter run
```

Build del APK arm64 (única distribución):

```sh
export ANDROID_NDK_HOME="$ANDROID_HOME/ndk/28.2.13676358"
cd app
flutter build apk --debug
# APK: app/build/app/outputs/flutter-apk/app-debug.apk
```

Gradle ejecuta `tool/build-android-ffi.sh`, que compila
`libuqoder_ffi.so` para `aarch64-linux-android` y la copia a
`app/android/app/src/main/jniLibs/arm64-v8a/`.

Variables de entorno útiles en desarrollo/pruebas:

```sh
export UQODER_NATIVE_LIBRARY=/ruta/absoluta/libuqoder_ffi.so  # défaut: target/debug/libuqoder_ffi.so
export UQODER_WORKSPACE=/ruta/al/proyecto                     # workspace por defecto (opcional)
export UQODER_SHELL=/system/bin/sh                            # shell/lanzador (p. ej. proot) (opcional)
```

Al abrir la sesión se fija el entorno del proceso: `TERM=xterm-256color`,
`HOME` y `TMPDIR` de la app, `PS1='${PWD##*/} $ '` y `LANG=C.UTF-8`.

## Convenciones de trabajo

- **Solo Android**: si aparece un archivo de otra plataforma, se elimina en
  el mismo commit que lo detecta.
- **Una pieza por commit**, cada commit con su prueba; mensajes de commit en
  castellano con prefijo (`feat:`, `fix:`, `docs:`, `refactor:`, `ci:`).
- Versiones `v0.N`; cada entrega se registra en `vitacora.md` (qué incluye,
  commit/tag, run de CI y resultado) y se etiqueta en git.
- `todo.md` es el backlog vivo: lo pendiente lleva dueño y criterio de
  aceptación. Antes de pasar correcciones nuevas, partir del último estado
  verde en GitHub (main + tag).
- Los diagramas de `docs/*.md` son mermaid editables: se modifican con el
  código, no detrás de él.
- Las pruebas importantes de v0.1: arquitectura (`app/test/architecture_test.dart`),
  dominio/aplicación, widgets y golden, sesión de terminal persistente
  (`terminal_session_survival_test.dart`), PTY real vía FFI
  (`ffi_terminal_adapter_test.dart`) y PTY en Rust (`crates/uqoder-runtime/tests/pty.rs`).

## Documentación de referencia

- `reglas.md` — reglas inquebrantables (solo Android, castellano, un commit
  por pieza con su test, puertos congelados).
- `todo.md` — backlog vivo de la iteración actual.
- `vitacora.md` — registro de versiones entregadas.
- `docs/vision.md` — visión del IDE.
- `docs/arquitectura.md` — capas hexagonales, flujo del PTY y tabla de la ABI.
- `docs/puertos.md` — contratos congelados de `TerminalPort` y `WorkspacePort`.
- `docs/diseno.md` — tokens de diseño y layout del workbench.
- `docs/verificacion.md` — comandos y cobertura de pruebas.
- `docs/roadmap.md` — siguientes versiones (rootfs embebido, LSP, Git, depuración: fuera de alcance por ahora).
- `docs/licensing.md` — licencias y procedencia.
