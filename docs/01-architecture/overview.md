# Arquitectura

```text
TerminalView / Editor / Explorador (Flutter)
                 │
       TerminalController
       ├─ xterm.dart: parser VT, entrada y viewport
       └─ NativeTerminalSession: dart:ffi + polling de 16 ms
                 │ C ABI, ptr + len, catch_unwind
       uqoder-ffi: handles opacos y validación
                 │
       uqoder-runtime
       ├─ portable-pty: master/slave, proceso y tamaño
       ├─ hilo lector → cola de bytes → read no bloqueante
       └─ cola de entrada → hilo escritor
```

El workspace tiene una ruta separada: `WorkspaceController` y `WorkspaceRepository` usan `dart:io`. El texto no se copia a Rust porque el motor de edición no es la responsabilidad de este corte; `TextEditingController` es su única fuente de verdad.

## Arranque y salida

1. Flutter solicita `uqoder_session_open(cwd, command, rows, cols)`.
2. Rust parsea el comando con `shell-words` y ejecuta directamente programa + argumentos. No existe un `sh -c` intermedio para el launcher.
3. El hilo lector envía bytes a una cola. Dart drena la cola sin bloquear y los alimenta a un decoder UTF-8 incremental y a `xterm.dart`.
4. `Terminal.onOutput` envía teclado al hilo escritor; `onResize` cambia el PTY.
5. Al terminar el proceso, Dart drena la salida final y cierra el stream. Al destruir la sesión, Rust mata/espera al hijo si aún vive y libera el handle.

## ABI

| Símbolo | Contrato |
| --- | --- |
| `uqoder_session_open` | cwd UTF-8 obligatorio; comando opcional; devuelve handle o null + diagnóstico |
| `uqoder_session_write` | Encola bytes de entrada |
| `uqoder_session_read` | Devuelve bytes disponibles, 0 o status negativo |
| `uqoder_session_resize` | Recibe rows, cols como `u16` |
| `uqoder_session_is_alive` | 1 vivo, 0 terminado, negativo error |
| `uqoder_session_close` | Cierra de forma idempotente sin liberar el handle |
| `uqoder_session_free` | Cierra y libera; acepta null |

Estados: `0` OK; `-1` puntero nulo; `-2` UTF-8 inválido; `-3` argumento inválido; `-4` E/S; `-5` cerrado; `-6` panic contenido.

Todos los símbolos validan punteros y contienen panics. Los textos no son C strings. Flutter nunca libera handles todavía en uso.

## Configuración del proceso

- `UQODER_SHELL`: comando y argumentos; tiene prioridad.
- Android: `/system/bin/sh`.
- Otros Unix: `$SHELL`, luego `/bin/sh`.
- `UQODER_WORKSPACE`: cwd inicial y raíz del explorador.
- `UQODER_NATIVE_LIBRARY`: ruta explícita de la biblioteca para desarrollo/diagnóstico.

Una futura distribución `proot` será un launcher del mismo runtime, no una segunda arquitectura de terminal. La capa de rutas virtuales deberá definirse junto con esa distribución.
