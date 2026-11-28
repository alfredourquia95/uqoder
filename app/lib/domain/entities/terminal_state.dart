/// Estados visibles del ciclo de vida de una sesión PTY.
enum TerminalStatus {
  /// La sesión todavía no está lista para recibir entrada.
  starting,

  /// El proceso está vivo y acepta escritura.
  ready,

  /// El proceso terminó de forma normal.
  exited,

  /// La apertura, lectura o escritura falló.
  error,
}

/// Fotografía inmutable del estado del terminal.
///
/// El [TerminalController] la usa para decidir si puede enviar entrada y qué
/// mensaje mostrar cuando algo falla. No contiene el parser ni la sesión.
final class TerminalState {
  const TerminalState(this.status, {this.error});

  /// Estado actual de la sesión.
  final TerminalStatus status;

  /// Diagnóstico legible cuando [status] es [TerminalStatus.error].
  final String? error;

  /// Atajo para comprobar si se puede escribir en el proceso.
  bool get canAcceptInput => status == TerminalStatus.ready;
}
