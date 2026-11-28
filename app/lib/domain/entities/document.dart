import 'package:path/path.dart' as p;

/// Documento de texto abierto en el workbench.
///
/// Es una entidad de dominio pura: no conoce Flutter, ni el disco, ni la sesión
/// de terminal. El [DocumentController] es quien decide cuándo se guarda y
/// quién notifica a la interfaz.
final class Document {
  Document({
    required this.path,
    required this.text,
    String? savedText,
  }) : savedText = savedText ?? text;

  /// Ruta absoluta del archivo en el workspace.
  final String path;

  /// Texto actual del documento. Es la única fuente de verdad del contenido.
  String text;

  /// Último texto confirmado en disco. Sirve para calcular [isDirty].
  String savedText;

  /// Nombre visible en pestañas y listados.
  String get name => p.basename(path);

  /// Extensión en minúsculas, por ejemplo `.dart`.
  String get extension => p.extension(path).toLowerCase();

  /// Número de líneas que se muestra en la barra de estado.
  int get lineCount => '\n'.allMatches(text).length + 1;

  /// Hay cambios locales que todavía no se han escrito en disco.
  bool get isDirty => text != savedText;

  /// Reemplaza el contenido sin tocar el estado de guardado.
  void updateText(String value) {
    if (text == value) return;
    text = value;
  }

  /// Marca el texto actual como la versión persistida.
  void markSaved() {
    savedText = text;
  }
}
