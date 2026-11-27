# uqoder

**uqoder** es un entorno de desarrollo móvil construido alrededor de una sesión de terminal real. Flutter presenta el trabajo; Rust posee el proceso, el PTY y su ciclo de vida.

El proyecto ha sido replanteado desde cero. Ya no es un editor con botones para funciones futuras: el primer recorrido completo es **abrir un proyecto → crear o editar un archivo → guardarlo → ejecutarlo en el terminal**.

## Corte actual

- PTY real mediante `portable-pty`, con entrada, salida no bloqueante, redimensionado y cierre del proceso.
- Emulación de terminal con `xterm.dart`; no hay salida simulada ni backend en memoria.
- Navegación móvil persistente entre **Terminal**, **Archivos** y **Editor**; `NavigationRail` en pantallas anchas.
- Explorador con navegación acotada al workspace, creación de archivos/carpetas y lectura UTF-8.
- Documentos deduplicados, aviso antes de descartar cambios y guardado atómico.
- Acción **Ejecutar** para shell, Python, JavaScript, Dart, Ruby y Perl: guarda y envía el comando a la sesión activa.
- Integración Dart↔Rust probada con `/bin/sh` real.

### Alcance exacto del runtime

En Linux se abre `$SHELL` o `/bin/sh`. En Android se abre `/system/bin/sh`. `UQODER_SHELL` permite definir otro ejecutable y sus argumentos, incluido un lanzador `proot` correctamente instalado.

**Todavía no se incluye una distribución Linux embebida ni un rootfs descargable.** Android ofrece el shell real del dispositivo en este corte; no se presenta como si fuese Alpine, Debian o Ubuntu. La distribución embebida es la siguiente etapa del producto.

## Estructura

```text
crates/
  uqoder-runtime/   # Comando, PTY, hilos de E/S y ciclo de vida
  uqoder-ffi/       # ABI C explícita y panic-safe para Flutter
app/
  lib/src/terminal/   # Bindings, sesión y emulación de terminal
  lib/src/workspace/  # Disco, documentos y navegación
  lib/src/ui/         # Experiencia móvil/adaptativa
  test/               # Unidad, widgets e integración nativa
tool/build-android-ffi.sh
```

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
- `docs/01-architecture/overview.md`: flujo y contrato nativo.
- `docs/03-delivery/roadmap.md`: siguientes etapas.
- `docs/03-delivery/verification.md`: evidencia de verificación.
- `todo.md`: estado operativo actual.
