# Arquitectura

## Capas hexagonales (app/lib)

```text
presentation/    # widgets puros (modelo + callbacks) y design system
  design_system/  # uqoder_tokens.dart (única fuente de colores/fuentes/duraciones) + uqoder_theme.dart
  components/     # ActivityBar, SideBar, FileTree, EditorTabs, Breadcrumbs, EditorPane,
                  # BottomPanel, TerminalPane, ExtraKeysRow, StatusBar, CommandPalette, WorkbenchShell
  screens/        # workbench_screen.dart (diálogos y avisos; une modelos con widgets)
        │  importa SOLO domain + application (+ paquetes de UI externos)
application/     # DocumentController, TerminalController, WorkbenchController
  usecases/       # OpenDocument, SaveDocument, SaveAndRun
        │  importa SOLO domain (+ flutter/foundation, xterm, path)
infrastructure/  # FfiTerminalAdapter (dart:ffi), IoWorkspaceAdapter (dart:io),
        │          # ProcessInterpreterChecker (which/PATH)
        │  implementa los puertos; no importa application ni presentation
domain/          # entidades (Document, FileNode, TerminalState, StatusModel, Command)
  ports/         # TerminalPort, WorkspacePort — contratos congelados
```

La inyección de dependencias ocurre únicamente en `main()`: adapters → casos de
uso → controladores → pantalla. El test `app/test/architecture_test.dart`
escanea los imports de `lib/` y falla si una capa rompe las reglas; también
comprueba que no haya colores, fuentes ni duraciones hardcodeados fuera de
`uqoder_tokens.dart`.

Reglas específicas:

- `xterm.dart`: el parser `Terminal` vive en `application` (dentro de
  `TerminalController`); `TerminalView` solo aparece en `presentation`
  (`TerminalPane`). La sesión sobrevive a los cambios de vista/pestaña porque
  el `Terminal` se conserva y solo se repinta.
- `code_forge`: el `CodeForgeController` vive dentro de `EditorPane`; el
  estado de documentos (dirty, deduplicación, guardado) vive en
  `DocumentController`.
- `TerminalPane` usa `hardwareKeyboardOnly` en `TerminalView` para que xterm
  no abra conexión IME (eso causaba el caret fantasma); el teclado suave entra
  por un campo de texto oculto y transparente que traduce el texto a bytes.

## Puertos congelados (contratos del sprint v0.2)

### TerminalPort (`app/lib/domain/ports/terminal_port.dart`)

```dart
abstract interface class TerminalPort {
  Stream<Uint8List> get output;                 // bytes que produce el proceso
  Stream<TerminalState> get state;              // ciclo de vida de la sesión
  void write(Uint8List bytes);                  // entrada sin bloquear la UI
  void resize(int rows, int cols);              // primero filas, luego columnas
  Future<void> open({required String cwd, String? command});
  Future<void> close();                         // idempotente
}
```

Adaptador real: `FfiTerminalAdapter` (FFI contra `uqoder-ffi`). Al abrir la
sesión envuelve el comando con `env` para fijar `TERM=xterm-256color`,
`HOME=<documentos de la app>`, `PS1='${PWD##*/} $ '`, `LANG=C.UTF-8` y
`TMPDIR=<caché de la app>`, sin tocar la ABI de `crates/`.

### WorkspacePort (`app/lib/domain/ports/workspace_port.dart`)

```dart
abstract interface class WorkspacePort {
  Future<List<FileNode>> list(String path);
  Future<String> readUtf8(String path);         // límite 4 MiB, UTF-8 válido
  Future<void> writeAtomic(String path, String content); // temporal + rename
  Future<void> createFile(String path);
  Future<void> createDir(String path);
  Future<bool> exists(String path);
}
```

Adaptador real: `IoWorkspaceAdapter` (`dart:io`).

### SaveAndRun

`SaveAndRun` = `writeAtomic` + comprobación del intérprete (función inyectada;
en infraestructura se resuelve con `which` y, como respaldo, recorriendo el
`PATH`) + `write` en el `TerminalPort`. Si falta el intérprete, devuelve un
mensaje claro y **no** ejecuta nada.

## PTY y Rust (sin cambios de ABI en este sprint)

```text
TerminalPane (presentation)
      │  Terminal (parser) + TerminalPort
TerminalController (application)
      │  C ABI, ptr + len, catch_unwind
uqoder-ffi: handles opacos y validación
      │
uqoder-runtime
├─ portable-pty: master/slave, proceso y tamaño
├─ hilo lector → cola ACOTADA (256 eventos) → read no bloqueante con backpressure
└─ cola de entrada → hilo escritor
```

El hilo lector publica en un canal acotado (`OUTPUT_QUEUE_LIMIT = 256` eventos
de hasta 8 KiB): cuando Dart no lee, el `send` bloquea y el proceso hijo
recibe backpressure a través del búfer del PTY. Verificado con
`yes | head -n 100000` en `crates/uqoder-runtime/tests/pty.rs`.

## Arranque y salida

1. Flutter solicita `uqoder_session_open(cwd, command, rows, cols)`.
2. Rust parsea el comando con `shell-words` y ejecuta directamente programa + argumentos. No existe un `sh -c` intermedio para el launcher (el envoltorio `env` de la capa Dart solo fija variables de entorno).
3. El hilo lector envía bytes a la cola acotada. Dart drena la cola sin bloquear y alimenta un decoder UTF-8 incremental y `xterm.dart`.
4. `Terminal.onOutput` envía el teclado al hilo escritor; `onResize` cambia el tamaño del PTY.
5. Al terminar el proceso, Dart drena la salida final y marca el estado `exited`. Al destruir la sesión, Rust mata/espera al hijo si aún vive y libera el handle.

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

La aplicación Android usa el `applicationId` `dev.uqoder.app`.

Una futura distribución `proot` será un launcher del mismo runtime, no una segunda arquitectura de terminal. La capa de rutas virtuales deberá definirse junto con esa distribución.
