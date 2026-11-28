import '../../domain/entities/document.dart';
import '../../domain/ports/workspace_port.dart';

/// Caso de uso: persistir el contenido actual de un documento.
///
/// La escritura atómica vive en el adaptador de workspace; este caso de uso
/// solo expresa la intención y mantiene la capa de aplicación libre de IO.
final class SaveDocument {
  const SaveDocument(this.workspace);

  final WorkspacePort workspace;

  Future<void> call(Document document) {
    return workspace.writeAtomic(document.path, document.text);
  }
}
