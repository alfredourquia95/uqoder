# uqoder

**uqoder** es un **IDE para Android** construido alrededor de una sesión de terminal real, pensado para usarse con **teclado y ratón** (experiencia tipo laptop en una tablet). Flutter presenta el trabajo; Rust posee el proceso, el PTY y su ciclo de vida.

La única distribución es el **APK** (`applicationId` `dev.uqoder.app`): no hay builds de Linux, Windows ni web. La versión actual es **v0.1.0** (ver `vitacora.md`); el backlog vivo está en `todo.md` y las reglas del proyecto en `reglas.md`.

El recorrido completo es **abrir un proyecto → crear o editar un archivo → guardarlo → ejecutarlo en el terminal**.

## Corte actual (v0.1.0)

- **Workbench estilo VS Code**: barra de actividad, sidebar con explorador de archivos, pestañas de editor con resaltado (`code_forge`), breadcrumbs, panel inferior con terminal, fila de teclas extra, barra de estado y paleta de comandos. Responsive: layout completo desde 840 dp, sidebar en overlay hasta 600 dp y navegación inferior en pantallas pequeñas.
- PTY real mediante `portable-pty`, con entrada, salida no bloqueante, redimensionado y cierre del proceso. La cola del hilo lector es **acotada (256 eventos)**: si la app no lee, el proceso hijo recibe *backpressure* en lugar de crecer la memoria sin control.
- Emulación de terminal con `xterm.dart`; no hay salida simulada ni backend en memoria. La sesión sobrevive a los cambios de vista, pestaña o panel.
- Al abrir la sesión se fija el entorno del proceso: `TERM=xterm-256color`, `HOME` y `TMPDIR` de la app, `PS1='${PWD##*/} $ '` y `LANG=C.UTF-8`.
- Explorador con navegación acotada al workspace, creación de archivos/carpetas y lectura UTF-8.
- Documentos deduplicados, aviso antes de descartar cambios y guardado atómico (temporal + rename).
- Acción **Guardar y ejecutar** para shell, Python, JavaScript, Dart, Ruby y Perl: guarda, verifica que el intérprete exista (`which`) y envía el comando a la sesión activa.
- Integración Dart↔Rust probada con `/bin/sh` real.

### Alcance exacto del runtime

En el dispositivo Android se abre `/system/bin/sh`. `UQODER_SHELL` permite definir otro ejecutable y sus argumentos, incluido un lanzador `proot` correctamente instalado.

**Todavía no se incluye una distribución Linux embebida ni un rootfs descargable.** Android ofrece el shell real del dispositivo; no se presenta como si fuese Alpine, Debian o Ubuntu. La distribución embebida es un recorrido futuro (`docs/roadmap.md`).

## Estructura

Arquitectura hexagonal: las dependencias apuntan hacia dentro y solo `main()` inyecta los adaptadores.

```text
crates/
  uqoder-runtime/   # Comando, PTY, hilos de E/S (cola acotada) y ciclo de vida
  uqoder-ffi/       # ABI C explícita y panic-safe para Flutter
app/
  lib/
    domain/         # Entidades y puertos (TerminalPort, WorkspacePort)
    application/    # Casos de uso y controladores (sin UI)
    infrastructure/ # Adaptadores FFI (dart:ffi) y de disco (dart:io)
    presentation/   # design_system (tokens), components (widgets puros) y screens
  test/             # Unidad, widgets, golden, arquitectura e integración nativa
  fonts/            # Inter y JetBrains Mono (OFL)
tool/build-android-ffi.sh
```

La app Android usa el `applicationId` `dev.uqoder.app`. Las reglas de dependencias entre capas se verifican en CI con `app/test/architecture_test.dart`.

## Desarrollo

Requisitos: Rust con `rustfmt` y `clippy`, Flutter 3.50 / Dart 3.14 y, para Android, NDK 28.2.

```sh
cargo fmt --all -- --check
cargo clippy --workspace --all-targets -- -D warnings
cargo test --workspace
cargo build -p uqoder-ffi

cd app
flutter pub get
flutter analyze
flutter test
flutter run                     # dispositivo Android conectado (adb)
```

En desarrollo y pruebas de CI la app carga `target/debug/libuqoder_ffi.so` del host; para apuntar a otra biblioteca:

```sh
export UQODER_NATIVE_LIBRARY=/ruta/absoluta/libuqoder_ffi.so
export UQODER_WORKSPACE=/ruta/al/proyecto   # opcional
```

### APK arm64 (única distribución)

```sh
export ANDROID_NDK_HOME="$ANDROID_HOME/ndk/28.2.13676358"
cd app
flutter build apk --debug
# APK: app/build/app/outputs/flutter-apk/app-debug.apk
```

Gradle ejecuta `tool/build-android-ffi.sh`, genera `jniLibs/arm64-v8a` y empaqueta la biblioteca. El script no modifica el NDK ni contiene rutas personales. El CI compila este APK en cada push a `main` usando cachés agresivos (SDK/NDK, `target/` de Rust, pub y Gradle) y lo publica como artifact.

## Documentación

- `reglas.md`: reglas inquebrantables (solo Android, castellano, un commit por pieza con su test, puertos congelados).
- `todo.md`: backlog vivo de la iteración actual.
- `vitacora.md`: registro de versiones entregadas (v0.1.0, CI, pruebas en dispositivo).
- `docs/vision.md`: visión del IDE con teclado y ratón (diagrama mermaid).
- `docs/arquitectura.md`: capas hexagonales, flujo del PTY con cola acotada y ABI (diagramas mermaid).
- `docs/puertos.md`: contratos congelados de `TerminalPort` y `WorkspacePort`.
- `docs/diseno.md`: tokens de diseño y layout del workbench (diagrama mermaid).
- `docs/verificacion.md`: comandos y cobertura de pruebas.
- `docs/roadmap.md`: siguientes versiones.
- `docs/licensing.md`: licencias y procedencia.
