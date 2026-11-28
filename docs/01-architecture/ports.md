# Contratos de puertos (congelados en el sprint v0.2)

Los puertos son interfaces de Dart en `app/lib/domain/ports/`. La capa de
aplicación solo conoce estos contratos; las implementaciones concretas viven en
`infrastructure/` y se inyectan en `main()`.

## TerminalPort

```dart
abstract interface class TerminalPort {
  /// Bytes que produce el proceso. El consumidor los decodifica (UTF-8
  /// incremental) y los alimenta al parser de xterm.
  Stream<Uint8List> get output;

  /// Cambios de estado del ciclo de vida: starting, ready, exited, error.
  Stream<TerminalState> get state;

  /// Encola bytes de entrada sin bloquear el hilo de UI.
  void write(Uint8List bytes);

  /// Cambia el tamaño del PTY. Orden: filas, columnas.
  void resize(int rows, int cols);

  /// Abre la sesión en [cwd], opcionalmente con un [command] explícito.
  Future<void> open({required String cwd, String? command});

  /// Cierra el proceso y libera recursos. Idempotente.
  Future<void> close();
}
```

- Implementación real: `FfiTerminalAdapter` (`app/lib/infrastructure/ffi_terminal_adapter.dart`).
- En pruebas: `FakeTerminalPort` (`app/test/fakes.dart`).
- El adaptador FFI fija el entorno del proceso al abrir (`TERM`, `HOME`,
  `PS1`, `LANG`, `TMPDIR`) envolviendo el comando con `env`, sin cambiar la
  ABI de `crates/`.
- La sesión sobrevive a cambios de vista/pestaña: `TerminalController`
  conserva el `Terminal` y solo cancela/reabre el puerto al reiniciar
  explícitamente. Test: `app/test/terminal_session_survival_test.dart`.

## WorkspacePort

```dart
abstract interface class WorkspacePort {
  /// Lista una carpeta y devuelve sus hijos directos ordenados
  /// (carpetas primero, luego orden alfabético).
  Future<List<FileNode>> list(String path);

  /// Lee un archivo de texto UTF-8 (límite de 4 MiB; falla si es binario).
  Future<String> readUtf8(String path);

  /// Escritura atómica: archivo temporal + rename, sin dejar restos.
  Future<void> writeAtomic(String path, String content);

  /// Crea un archivo vacío; falla si ya existe.
  Future<void> createFile(String path);

  /// Crea una carpeta; falla si ya existe.
  Future<void> createDir(String path);

  /// Indica si la ruta existe.
  Future<bool> exists(String path);
}
```

- Implementación real: `IoWorkspaceAdapter` (`dart:io`, no sigue symlinks).
- En pruebas: `FakeWorkspacePort`.

## Caso de uso SaveAndRun

`SaveAndRun` (application/usecases/save_and_run.dart) compone:

1. `WorkspacePort.writeAtomic` del documento activo (guarda antes de ejecutar).
2. Comprobación del intérprete con una función inyectada
   (`InterpreterAvailable`); en producción la implementa
   `ProcessInterpreterChecker` con `which` y respaldo por `PATH`.
3. `TerminalPort.write` con la línea de comando y `\r`.

Si el intérprete no existe, el resultado trae un mensaje claro
(`No se encontró «python3». Instálalo o revisa el PATH.`) y **no** se escribe
nada en el terminal. La asociación extensión → intérprete está en
`runCommandForPath` (mismo archivo).
