import 'dart:typed_data';

import '../entities/terminal_state.dart';

/// Contrato de una sesión de terminal real.
///
/// La implementación concreta vive en `infrastructure` y puede usar FFI. La
/// capa de aplicación solo ve este puerto, de modo que las pruebas pueden
/// sustituirlo por un doble sin abrir procesos.
abstract interface class TerminalPort {
  /// Bytes que produce el proceso. El consumidor los decodifica e interpreta.
  Stream<Uint8List> get output;

  /// Cambios de estado del ciclo de vida de la sesión.
  Stream<TerminalState> get state;

  /// Encola bytes de entrada sin bloquear el hilo de UI.
  void write(Uint8List bytes);

  /// Cambia el tamaño del PTY. El orden es filas, columnas.
  void resize(int rows, int cols);

  /// Abre la sesión en [cwd], opcionalmente con un [command] explícito.
  Future<void> open({required String cwd, String? command});

  /// Cierra el proceso y libera los recursos. Debe ser idempotente.
  Future<void> close();
}
