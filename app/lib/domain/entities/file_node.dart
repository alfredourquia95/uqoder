/// Entrada de archivo o carpeta que consume el árbol del explorador.
///
/// [depth] indica el nivel de anidamiento para dibujar las guías de
/// indentación. [isExpanded] solo tiene sentido en carpetas y permite que la
/// vista sepa si debe mostrar el chevron abierto o cerrado.
final class FileNode {
  const FileNode({
    required this.path,
    required this.name,
    required this.isDirectory,
    this.depth = 0,
    this.isExpanded = false,
  });

  /// Ruta absoluta dentro del workspace.
  final String path;

  /// Nombre que se muestra al usuario.
  final String name;

  /// `true` para carpetas, `false` para archivos.
  final bool isDirectory;

  /// Nivel de anidamiento dentro del árbol visible.
  final int depth;

  /// Indica si una carpeta está desplegada.
  final bool isExpanded;

  /// Copia inmutable con los valores que cambian al navegar el árbol.
  FileNode copyWith({int? depth, bool? isExpanded}) {
    return FileNode(
      path: path,
      name: name,
      isDirectory: isDirectory,
      depth: depth ?? this.depth,
      isExpanded: isExpanded ?? this.isExpanded,
    );
  }
}
