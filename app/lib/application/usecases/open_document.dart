import '../../domain/entities/document.dart';
import '../../domain/ports/workspace_port.dart';

/// Caso de uso: leer un archivo y convertirlo en un [Document].
///
/// No decide si el documento ya está abierto; la deduplicación es
/// responsabilidad del [DocumentController], que conoce la lista actual.
final class OpenDocument {
  const OpenDocument(this.workspace);

  final WorkspacePort workspace;

  Future<Document> call(String path) async {
    final text = await workspace.readUtf8(path);
    return Document(path: path, text: text);
  }
}
