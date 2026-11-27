import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;

import 'workspace_repository.dart';

final class OpenDocument extends ChangeNotifier {
  OpenDocument({required this.path, required String text})
    : _savedText = text,
      _lastText = text,
      controller = TextEditingController(text: text) {
    controller.addListener(_onChanged);
  }

  final String path;
  final TextEditingController controller;
  String _savedText;
  String _lastText;
  bool isDirty = false;

  String get name => p.basename(path);
  String get text => controller.text;
  int get lineCount => controller.text.split('\n').length;

  void _onChanged() {
    if (controller.text == _lastText) return;
    _lastText = controller.text;
    isDirty = controller.text != _savedText;
    notifyListeners();
  }

  void markSaved() {
    _savedText = controller.text;
    _lastText = controller.text;
    isDirty = false;
    notifyListeners();
  }

  @override
  void dispose() {
    controller.removeListener(_onChanged);
    controller.dispose();
    super.dispose();
  }
}

final class WorkspaceController extends ChangeNotifier {
  WorkspaceController({required this.root, required this.repository})
    : currentDirectory = root;

  final String root;
  final WorkspaceRepository repository;
  final List<OpenDocument> _documents = [];

  String currentDirectory;
  String? activePath;
  List<WorkspaceEntry> entries = const [];
  String? error;
  bool isBusy = false;
  int _requestSerial = 0;
  bool _disposed = false;

  List<OpenDocument> get documents => List.unmodifiable(_documents);
  String get workspaceName => p.basename(root);
  bool get canGoUp => !p.equals(currentDirectory, root);
  String get currentRelativePath {
    final relative = p.relative(currentDirectory, from: root);
    return relative == '.' ? workspaceName : '$workspaceName/$relative';
  }

  OpenDocument? get activeDocument {
    for (final document in _documents) {
      if (document.path == activePath) return document;
    }
    return null;
  }

  Future<void> initialize() => refresh();

  Future<void> refresh() async {
    final request = ++_requestSerial;
    final directory = currentDirectory;
    isBusy = true;
    error = null;
    _notify();
    try {
      final result = await repository.list(directory);
      if (_disposed || request != _requestSerial) return;
      entries = result;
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

  Future<void> goUp() async {
    if (!canGoUp) return;
    currentDirectory = p.dirname(currentDirectory);
    await refresh();
  }

  Future<void> openEntry(WorkspaceEntry entry) async {
    if (entry.isDirectory) {
      currentDirectory = entry.path;
      await refresh();
      return;
    }

    final existing = _indexOf(entry.path);
    if (existing >= 0) {
      activePath = _documents[existing].path;
      _notify();
      return;
    }

    isBusy = true;
    error = null;
    _notify();
    try {
      final text = await repository.readText(entry.path);
      if (_disposed) return;
      final existingAfterRead = _indexOf(entry.path);
      if (existingAfterRead >= 0) {
        activePath = _documents[existingAfterRead].path;
        return;
      }
      final document = OpenDocument(path: entry.path, text: text);
      document.addListener(_notify);
      _documents.add(document);
      activePath = document.path;
    } on Object catch (exception) {
      if (_disposed) return;
      error = 'No se pudo abrir ${entry.name}: $exception';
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
    final document = _documents.removeAt(index);
    document.removeListener(_notify);
    document.dispose();
    if (wasActive) {
      activePath = _documents.isEmpty ? null : _documents.last.path;
    }
    _notify();
  }

  Future<bool> saveActive() async {
    final document = activeDocument;
    if (document == null) return false;
    try {
      await repository.saveText(document.path, document.text);
      if (_disposed) return false;
      document.markSaved();
      error = null;
      return true;
    } on Object catch (exception) {
      if (!_disposed) {
        error = 'No se pudo guardar ${document.name}: $exception';
        _notify();
      }
      return false;
    }
  }

  Future<bool> createFile(String name) async {
    try {
      final entry = await repository.createFile(currentDirectory, name);
      if (_disposed) return false;
      await refresh();
      await openEntry(entry);
      return error == null;
    } on Object catch (exception) {
      error = 'No se pudo crear el archivo: $exception';
      _notify();
      return false;
    }
  }

  Future<bool> createDirectory(String name) async {
    try {
      await repository.createDirectory(currentDirectory, name);
      if (_disposed) return false;
      await refresh();
      return error == null;
    } on Object catch (exception) {
      error = 'No se pudo crear la carpeta: $exception';
      _notify();
      return false;
    }
  }

  void clearError() {
    error = null;
    _notify();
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
    for (final document in _documents) {
      document.removeListener(_notify);
      document.dispose();
    }
    super.dispose();
  }
}
