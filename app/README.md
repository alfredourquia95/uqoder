# uqoder — app Flutter (solo Android)

Aplicación Android del IDE uqoder: PTY real en Rust, workbench estilo VS Code
pensado para usarse con **teclado y ratón** (experiencia tipo laptop en una
tablet). La única forma de distribución es el **APK**; no se compilan ni se
mantienen builds de Linux, Windows, macOS ni web.

```sh
cargo build -p uqoder-ffi       # desde la raíz del repositorio
cd app
flutter pub get
flutter analyze
flutter test                    # incluye PTY real (/bin/sh) y widgets
flutter run                     # dispositivo Android conectado
flutter build apk --debug       # APK de desarrollo
```

`FfiTerminalAdapter` carga `libuqoder_ffi.so` desde `jniLibs` (la genera
`tool/build-android-ffi.sh` vía Gradle). En pruebas de CI/desarrollo puede
apuntarse a otra biblioteca con `UQODER_NATIVE_LIBRARY`; `UQODER_WORKSPACE` y
`UQODER_SHELL` permiten configurar el workspace y el shell.

La organización del código está descrita en `../docs/arquitectura.md` y los
contratos de los puertos en `../docs/puertos.md`. Las reglas del proyecto
(solo Android, castellano, un commit por pieza con su test) están en
`../reglas.md`.
