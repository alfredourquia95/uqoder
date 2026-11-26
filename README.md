# uqoder

**uqoder** es un IDE para móvil y escritorio con núcleo Rust y shell Flutter, reingeniería inversa y reimaginación de [j-code-android](https://github.com/blamspotdev/j-code-android) con una interfaz diseñada para superar a VS Code.

## Estructura

```
crates/
  uqoder-core/   # Modelo de documento puro en Rust (Ropey) + escaneo de espacio de trabajo
  uqoder-ffi/    # ABI C estable consumido por Flutter mediante dart:ffi
app/             # Aplicación Flutter (interfaz de trabajo, estado, backends)
docs/            # Documentación de producto, arquitectura, ingeniería inversa y entrega
todo.md          # Control de iteraciones: plan ordenado, corte actual, evidencia
```

## Corte vertical actual (v0.1)

Implementado y probado:

- Explorador de espacio de trabajo (listar, navegar, abrir archivos)
- Pestañas / documentos con apertura deduplicada y cierre seguro
- Edición con seguimiento de revisión y estado modificado (dirty)
- Guardado en disco (ruta explícita o ruta existente)
- Almacenamiento de documentos: biblioteca nativa Rust vía FFI cuando está disponible, respaldo en memoria Dart explícito de lo contrario

Explícitamente **no implementado aún**: terminal, LSP, panel de salida, paleta de comandos (mostrados como placeholders en la UI).

## Inicio rápido

```sh
# Núcleo Rust + FFI (8 pruebas)
cargo test --workspace

# Compilar la biblioteca nativa que carga la app Flutter
cargo build -p uqoder-ffi

# App Flutter
cd app
flutter pub get
flutter test          # 12 pruebas
flutter analyze       # 0 errores, 0 advertencias
flutter run           # escritorio (linux) o dispositivo conectado
```

Configura `UQODER_NATIVE_LIBRARY=/abs/path/libuqoder_ffi.so` para forzar el backend nativo; de lo contrario la app usa el backend en memoria y la barra de estado lo indica.

Consulta `todo.md` para el plan completo y `docs/` para las decisiones de arquitectura, la auditoría de ingeniería inversa de j-code, las notas de licencia y la evidencia de verificación.
