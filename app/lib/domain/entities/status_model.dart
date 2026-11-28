/// Datos que pinta la barra de estado inferior.
///
/// Es un modelo de solo lectura: la lógica que calcula errores, warnings,
/// posición del cursor y lenguaje vive en la capa de aplicación.
final class StatusModel {
  const StatusModel({
    this.gitLabel,
    this.errors = 0,
    this.warnings = 0,
    this.line = 1,
    this.column = 1,
    this.encoding = 'UTF-8',
    this.language = 'Texto',
  });

  /// Rama o etiqueta de Git. En este corte es informativa y puede ser nula.
  final String? gitLabel;

  /// Número de errores activos (diagnósticos o ejecución).
  final int errors;

  /// Número de advertencias activas.
  final int warnings;

  /// Línea actual del cursor, base 1.
  final int line;

  /// Columna actual del cursor, base 1.
  final int column;

  /// Codificación del documento.
  final String encoding;

  /// Lenguaje detectado por extensión.
  final String language;
}
