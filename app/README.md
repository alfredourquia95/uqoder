# uqoder Flutter shell

Aplicación móvil/adaptativa para el runtime Rust del repositorio raíz.

```sh
cargo build -p uqoder-ffi       # desde la raíz
cd app
flutter pub get
flutter analyze
flutter test                    # incluye /bin/sh real y widgets
flutter run -d linux
```

`NativeTerminalSession` no tiene fallback en memoria. Si no carga la biblioteca, la pantalla Terminal muestra el diagnóstico. `UQODER_NATIVE_LIBRARY`, `UQODER_WORKSPACE` y `UQODER_SHELL` permiten configurar el desarrollo.

La organización del código está descrita en `../docs/01-architecture/overview.md`; las plataformas generadas por Flutter se conservan solo como shell de empaquetado.
