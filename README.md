# uqoder

**uqoder** es un entorno de desarrollo móvil construido alrededor de una sesión de terminal real. Flutter presenta el trabajo; Rust posee el proceso, el PTY y su ciclo de vida.

El proyecto ha sido replanteado desde cero. Ya no es un editor con botones para funciones futuras: el primer recorrido completo es **abrir un proyecto → crear o editar un archivo → guardarlo → ejecutarlo en el terminal**.

## Corte actual

- **Workbench estilo VS Code**: barra de actividad, sidebar con explorador de archivos, pestañas de editor con resaltado (`code_forge`), breadcrumbs, panel inferior con terminal, fila de teclas extra, barra de estado y paleta de comandos. Responsive: layout completo desde 840 dp, sidebar en overlay hasta 600 dp y navegación inferior en pantallas pequeñas.
- PTY real mediante `portable-pty`, con entrada, salida no bloqueante, redimensionado y cierre del proceso. La cola del hilo lector es **acotada (256 eventos)**: si la app no lee, el proceso hijo recibe *backpressure* en lugar de crecer la memoria sin control.
- Emulación de terminal con `xterm.dart`; no hay salida simulada ni backend en memoria. La sesión sobrevive a los cambios de vista, pestaña o panel.
- Al abrir la sesión se fija el entorno del proceso: `TERM=xterm-256color`, `HOME` y `TMPDIR` de la app, `PS1='${PWD##*/} $ '` y `LANG=C.UTF-8`.
- Explorador con navegación acotada al workspace, creación de archivos/carpetas y lectura UTF-8.
- Documentos deduplicados, aviso antes de descartar cambios y guardado atómico (temporal + rename).
- Acción **Guardar y ejecutar** para shell, Python, JavaScript, Dart, Ruby y Perl: guarda, verifica que el intérprete exista (`which`) y envía el comando a la sesión activa.
- Integración Dart↔Rust probada con `/bin/sh` real.

### Alcance exacto del runtime

En Linux se abre `$SHELL` o `/bin/sh`. En Android se abre `/system/bin/sh`. `UQODER_SHELL` permite definir otro ejecutable y sus argumentos, incluido un lanzador `proot` correctamente instalado.

**Todavía no se incluye una distribución Linux embebida ni un rootfs descargable.** Android ofrece el shell real del dispositivo en este corte; no se presenta como si fuese Alpine, Debian o Ubuntu. La distribución embebida es la siguiente etapa del producto.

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
flutter run -d linux
```

La app de desarrollo localiza `target/debug/libuqoder_ffi.so` desde `app/`. Para usar otra biblioteca:

```sh
export UQODER_NATIVE_LIBRARY=/ruta/absoluta/libuqoder_ffi.so
export UQODER_WORKSPACE=/ruta/al/proyecto   # opcional
```

### Android arm64

```sh
export ANDROID_NDK_HOME="$ANDROID_HOME/ndk/28.2.13676358"
cd app
flutter build apk --debug
```

Gradle ejecuta `tool/build-android-ffi.sh`, genera `jniLibs/arm64-v8a` y empaqueta la biblioteca. El script no modifica el NDK ni contiene rutas personales. El bundle Linux igualmente compila e instala la biblioteca en `lib/`.

## Documentación

- `docs/00-product/vision.md`: producto y criterios del corte.
- `docs/01-architecture/overview.md`: capas hexagonales, PTY con cola acotada y contrato nativo (ABI).
- `docs/01-architecture/ports.md`: contratos congelados de `TerminalPort` y `WorkspacePort`.
- `docs/03-delivery/roadmap.md`: siguientes etapas.
- `docs/03-delivery/verification.md`: evidencia de verificación.
- `todo.md`: estado operativo actual.
