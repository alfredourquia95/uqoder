# Contratos de puertos (congelados desde v0.1)

Los puertos son interfaces de Dart en `app/lib/domain/ports/`. La capa de
aplicación solo conoce estos contratos; las implementaciones concretas viven
en `infrastructure/` y se inyectan en `main()`.

## TerminalPort

```dart
abstract interface class TerminalPort {
  /// Bytes que produce el proceso (decodificación UTF-8 incremental en application).
  Stream<Uint8List> get output;

  /// Ciclo de vida de la sesión: starting, ready, exited, error.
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
- La sesión sobrevive a cambios de vista/pestaña: `TerminalController`
  conserva el `Terminal` de xterm y solo reabre el puerto al reiniciar.
  Prueba: `app/test/terminal_session_survival_test.dart`.

## WorkspacePort

```dart
abstract interface class WorkspacePort {
  /// Lista una carpeta (hijos directos; carpetas primero, luego alfabético).
  Future<List<FileNode>> list(String path);

  /// Lee un archivo UTF-8 (límite 4 MiB; falla si es binario).
  Future<String> readUtf8(String path);

  /// Escritura atómica: archivo temporal + rename.
  Future<void> writeAtomic(String path, String content);

  /// Crea un archivo vacío; falla si ya existe.
  Future<void> createFile(String path);

  /// Crea una carpeta; falla si ya existe.
  Future<void> createDir(String path);

  /// Indica si la ruta existe.
  Future<bool> exists(String path);
}
```

- Implementación real: `IoWorkspaceAdapter` (`dart:io`, sin seguir symlinks).
- En pruebas: `FakeWorkspacePort`.

## SaveAndRun

`SaveAndRun` (`app/lib/application/usecases/save_and_run.dart`):

1. `WorkspacePort.writeAtomic` del documento activo.
2. Comprobación del intérprete con función inyectada (`InterpreterAvailable`);
   en producción la resuelve `ProcessInterpreterChecker` con `which` y
   respaldo recorriendo el `PATH`.
3. `TerminalPort.write` con la línea de comando y `\r`.

Si falta el intérprete, el resultado trae un mensaje claro
(`No se encontró «python3». Instálalo o revisa el PATH.`) y **no** se ejecuta
nada. La asociación extensión → intérprete está en `runCommandForPath`.
