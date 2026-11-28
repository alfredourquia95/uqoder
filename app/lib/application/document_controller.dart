import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../domain/entities/document.dart';
import '../domain/entities/file_node.dart';
import '../domain/ports/workspace_port.dart';
import 'usecases/open_document.dart';
import 'usecases/save_document.dart';

/// Estado de los documentos y del árbol de archivos del workspace.
///
/// Aquí viven la deduplicación, el estado `dirty`, la navegación y la creación
/// de archivos. El editor visual solo notifica cambios de texto; nunca decide
/// si un documento está guardado.
final class DocumentController extends ChangeNotifier {
  DocumentController({
    required this.workspace,
    required this.root,
    required this.openDocument,
    required this.saveDocument,
  }) : currentDirectory = root;

  final WorkspacePort workspace;
  final String root;
  final OpenDocument openDocument;
  final SaveDocument saveDocument;

  final List<Document> _documents = [];
  final Set<String> _expanded = {};
  List<FileNode> _tree = const [];

  String currentDirectory;
  String? activePath;
  String? error;
  bool isBusy = false;
  int cursorLine = 1;
  int cursorColumn = 1;

  int _requestSerial = 0;
  bool _disposed = false;

  List<Document> get documents => List.unmodifiable(_documents);
  List<FileNode> get treeNodes => List.unmodifiable(_tree);
  String get workspaceName => p.basename(root);
  bool get canGoUp => !p.equals(currentDirectory, root);

  /// Ruta relativa que se muestra en breadcrumbs y en la cabecera.
  String get currentRelativePath {
    final relative = p.relative(currentDirectory, from: root);
    return relative == '.' ? workspaceName : '$workspaceName/$relative';
  }

  Document? get activeDocument {
    for (final document in _documents) {
      if (document.path == activePath) return document;
    }
    return null;
  }

  Future<void> initialize() => refresh();

  /// Vuelve a leer el árbol conservando las carpetas que estaban abiertas.
  Future<void> refresh() async {
    final request = ++_requestSerial;
    final expanded = Set<String>.from(_expanded);
    isBusy = true;
    error = null;
    _notify();
    try {
      final tree = await _loadTree(root, 0, expanded);
      if (_disposed || request != _requestSerial) return;
      _tree = tree;
    } on Object catch (exception) {
      if (_disposed || request != _requestSerial) return;
      error = 'No se pudo leer la carpeta: $exception';
    } finally {
      if (!_disposed && request == _requestSerial) {
        isBusy = false;
        _notify();
      }
    }
  }

  /// Carga recursivamente solo las carpetas que están expandidas.
  Future<List<FileNode>> _loadTree(
    String directory,
    int depth,
    Set<String> expanded,
  ) async {
    final entries = await workspace.list(directory);
    final result = <FileNode>[];
    for (final entry in entries) {
      final node = entry.copyWith(depth: depth);
      if (node.isDirectory && expanded.contains(node.path)) {
        result.add(node.copyWith(isExpanded: true));
        result.addAll(await _loadTree(node.path, depth + 1, expanded));
      } else {
        result.add(node);
      }
    }
    return result;
  }

  /// Abre un archivo o despliega/pliega una carpeta del árbol.
  Future<void> openNode(FileNode node) async {
    if (node.isDirectory) {
      await toggleDirectory(node);
    } else {
      await openPath(node.path);
    }
  }

  /// Despliega una carpeta o elimina sus descendientes del árbol visible.
  Future<void> toggleDirectory(FileNode node) async {
    if (!node.isDirectory) return;
    currentDirectory = node.path;
    if (_expanded.remove(node.path)) {
      _tree = _tree
          .where((item) => !p.isWithin(node.path, item.path))
          .map(
            (item) => item.path == node.path
                ? item.copyWith(isExpanded: false)
                : item,
          )
          .toList();
      _notify();
      return;
    }

    _expanded.add(node.path);
    try {
      final children = await workspace.list(node.path);
      if (_disposed) return;
      final index = _tree.indexWhere((item) => item.path == node.path);
      if (index < 0) return;
      final expandedNode = _tree[index].copyWith(isExpanded: true);
      final visible = [
        for (final child in children) child.copyWith(depth: node.depth + 1),
      ];
      _tree = [
        ..._tree.take(index),
        expandedNode,
        ...visible,
        ..._tree.skip(index + 1),
      ];
      _notify();
    } on Object catch (exception) {
      if (_disposed) return;
      error = 'No se pudo abrir la carpeta: $exception';
      _notify();
    }
  }

  /// Abre un archivo una sola vez. Si ya está abierto, solo lo activa.
  Future<void> openPath(String path) async {
    final existing = _indexOf(path);
    if (existing >= 0) {
      activePath = _documents[existing].path;
      _notify();
      return;
    }

    isBusy = true;
    error = null;
    _notify();
    try {
      final document = await openDocument(path);
      if (_disposed) return;
      final existingAfterRead = _indexOf(path);
      if (existingAfterRead >= 0) {
        activePath = _documents[existingAfterRead].path;
        return;
      }
      _documents.add(document);
      activePath = document.path;
    } on Object catch (exception) {
      if (_disposed) return;
      error = 'No se pudo abrir ${p.basename(path)}: $exception';
    } finally {
      if (!_disposed) {
        isBusy = false;
        _notify();
      }
    }
  }

  void selectDocument(String path) {
    if (_indexOf(path) < 0) return;
    activePath = path;
    _notify();
  }

  void closeDocument(String path) {
    final index = _indexOf(path);
    if (index < 0) return;
    final wasActive = activePath == path;
    _documents.removeAt(index);
    if (wasActive) {
      activePath = _documents.isEmpty ? null : _documents.last.path;
    }
    _notify();
  }

  /// Actualiza el texto que llega del editor y recalcula `dirty`.
  void updateText(String path, String text) {
    final index = _indexOf(path);
    if (index < 0) return;
    final document = _documents[index];
    if (document.text == text) return;
    document.updateText(text);
    _notify();
  }

  /// Posición del cursor que pinta la barra de estado.
  void updateCursor(int line, int column) {
    if (cursorLine == line && cursorColumn == column) return;
    cursorLine = line;
    cursorColumn = column;
    _notify();
  }

  Future<bool> saveActive() async {
    final document = activeDocument;
    if (document == null) return false;
    try {
      await saveDocument(document);
      if (_disposed) return false;
      document.markSaved();
      error = null;
      _notify();
      return true;
    } on Object catch (exception) {
      if (!_disposed) {
        error = 'No se pudo guardar ${document.name}: $exception';
        _notify();
      }
      return false;
    }
  }

  /// Marca como guardado un documento que ya se persistió desde otro caso de uso.
  void markSaved(Document document) {
    document.markSaved();
    _notify();
  }

  Future<bool> createFile(String name) async {
    try {
      final path = _childPath(name);
      await workspace.createFile(path);
      if (_disposed) return false;
      await refresh();
      await openPath(path);
      return error == null;
    } on Object catch (exception) {
      if (!_disposed) {
        error = 'No se pudo crear el archivo: $exception';
        _notify();
      }
      return false;
    }
  }

  Future<bool> createDirectory(String name) async {
    try {
      final path = _childPath(name);
      await workspace.createDir(path);
      if (_disposed) return false;
      await refresh();
      return error == null;
    } on Object catch (exception) {
      if (!_disposed) {
        error = 'No se pudo crear la carpeta: $exception';
        _notify();
      }
      return false;
    }
  }

  Future<void> goUp() async {
    if (!canGoUp) return;
    currentDirectory = p.dirname(currentDirectory);
    await refresh();
  }

  /// Navega el explorador a una carpeta dentro del workspace (por ejemplo al
  /// tocar un segmento de los breadcrumbs): la marca como directorio actual
  /// para crear archivos ahí y despliega sus ancestros en el árbol.
  Future<void> navigateToDirectory(String path) async {
    final canonical = p.canonicalize(path);
    if (!p.isWithin(root, canonical)) return;
    currentDirectory = canonical;
    // Despliega el destino (si es archivo, el árbol lo ignora) y todas las
    // carpetas intermedias para que la ruta quede visible.
    _expanded.add(canonical);
    var ancestor = p.dirname(canonical);
    while (p.isWithin(root, ancestor) && !p.equals(ancestor, root)) {
      _expanded.add(ancestor);
      ancestor = p.dirname(ancestor);
    }
    await refresh();
  }

  void clearError() {
    error = null;
    _notify();
  }

  /// Valida el nombre y lo confina al workspace antes de tocar el disco.
  String _childPath(String name) {
    final candidate = name.trim();
    if (candidate.isEmpty ||
        candidate == '.' ||
        candidate == '..' ||
        candidate.contains('/') ||
        candidate.contains('\\') ||
        candidate.contains('\u0000')) {
      throw ArgumentError.value(name, 'name', 'Nombre de archivo no válido');
    }
    final path = p.canonicalize(p.join(currentDirectory, candidate));
    if (!p.isWithin(root, path)) {
      throw ArgumentError.value(name, 'name', 'La ruta sale del workspace');
    }
    return path;
  }

  int _indexOf(String path) =>
      _documents.indexWhere((document) => p.equals(document.path, path));

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _requestSerial++;
    super.dispose();
  }
}
