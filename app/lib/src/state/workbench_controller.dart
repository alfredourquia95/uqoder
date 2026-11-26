import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;

import '../native/document_backend.dart';

final class SavePathRequiredException implements Exception {
  const SavePathRequiredException();

  @override
  String toString() => 'A file path is required before saving this document.';
}

final class EditorDocument extends ChangeNotifier {
  EditorDocument({
    required this.name,
    this.path,
    String text = '',
    DocumentBackend? backend,
  }) : _backend = backend ?? createDocumentBackend(text),
       controller = TextEditingController(text: text) {
    controller.addListener(onTextChanged);
  }

  final TextEditingController controller;
  final DocumentBackend _backend;
  String name;
  String? path;

  bool get isDirty => _backend.isDirty;
  bool get isNative => _backend.isNative;
  int get revision => _backend.revision;
  int get lineCount => _backend.lineCount;
  int get lengthBytes => _backend.lengthBytes;
  String get text => _backend.text;

  void onTextChanged() {
    _backend.replaceAll(controller.text);
    notifyListeners();
  }

  Future<void> save({String? savePath}) async {
    final target = savePath ?? path;
    if (target == null || target.trim().isEmpty) {
      throw const SavePathRequiredException();
    }
    await File(target).writeAsString(_backend.text, flush: true);
    path = target;
    name = p.basename(target);
    _backend.markSaved();
    notifyListeners();
  }

  @override
  void dispose() {
    controller.removeListener(onTextChanged);
    controller.dispose();
    _backend.dispose();
    super.dispose();
  }
}

final class WorkspaceFile {
  const WorkspaceFile({
    required this.path,
    required this.name,
    required this.isDirectory,
  });

  final String path;
  final String name;
  final bool isDirectory;
}

final class WorkspaceService {
  static const _hiddenDirectories = {'.git', '.dart_tool', 'build', 'target'};

  Future<List<WorkspaceFile>> list(String directory) async {
    final entities = await Directory(directory)
        .list(followLinks: false)
        .toList();
    final files = <WorkspaceFile>[];
    for (final entity in entities) {
      final name = p.basename(entity.path);
      final isDirectory = await FileSystemEntity.isDirectory(entity.path);
      if (isDirectory && _hiddenDirectories.contains(name)) continue;
      files.add(
        WorkspaceFile(path: entity.path, name: name, isDirectory: isDirectory),
      );
    }
    files.sort((left, right) {
      if (left.isDirectory != right.isDirectory) {
        return left.isDirectory ? -1 : 1;
      }
      return left.name.toLowerCase().compareTo(right.name.toLowerCase());
    });
    return files;
  }

  Future<String> readText(String path) => File(path).readAsString();
}

final class WorkbenchController extends ChangeNotifier {
  WorkbenchController({WorkspaceService? workspaceService})
    : _workspaceService = workspaceService ?? WorkspaceService(),
      root = Directory.current.path,
      currentDirectory = Directory.current.path {
    _addDocument(
      EditorDocument(
        name: 'welcome.rs',
        text: '''// uqoder · Rust-first development environment
fn main() {
    println!("Build something focused.");
}
''',
      ),
    );
  }

  final WorkspaceService _workspaceService;
  final List<EditorDocument> _documents = [];
  List<WorkspaceFile> entries = [];
  String root;
  String currentDirectory;
  var activeIndex = 0;
  var explorerVisible = true;
  var bottomPanelVisible = false;
  var _untitledCounter = 0;

  List<EditorDocument> get documents => List.unmodifiable(_documents);
  EditorDocument get activeDocument => _documents[activeIndex];
  String get workspaceName => p.basename(root);
  String get currentRelativePath {
    final relative = p.relative(currentDirectory, from: root);
    return relative == '.' ? '' : relative;
  }

  bool get canGoUp => !p.equals(currentDirectory, root);

  Future<void> initialize() => refresh();

  Future<void> refresh() async {
    entries = await _workspaceService.list(currentDirectory);
    notifyListeners();
  }

  Future<void> openWorkspace(String path) async {
    final directory = Directory(path);
    if (!await directory.exists()) {
      throw FileSystemException('Workspace does not exist', path);
    }
    root = directory.absolute.path;
    currentDirectory = root;
    await refresh();
  }

  Future<void> openEntry(WorkspaceFile entry) async {
    if (entry.isDirectory) {
      currentDirectory = entry.path;
      await refresh();
      return;
    }
    final existing = _documents.indexWhere((doc) => doc.path == entry.path);
    if (existing >= 0) {
      activeIndex = existing;
      notifyListeners();
      return;
    }
    final text = await _workspaceService.readText(entry.path);
    _addDocument(
      EditorDocument(name: entry.name, path: entry.path, text: text),
    );
  }

  void goUp() {
    if (!canGoUp) return;
    currentDirectory = p.dirname(currentDirectory);
    unawaited(refresh());
  }

  void newDocument() {
    _untitledCounter++;
    _addDocument(EditorDocument(name: 'untitled-$_untitledCounter.rs'));
  }

  void selectDocument(int index) {
    if (index < 0 || index >= _documents.length) return;
    activeIndex = index;
    notifyListeners();
  }

  void closeDocument(int index) {
    if (index < 0 || index >= _documents.length || _documents.length == 1) {
      return;
    }
    final document = _documents.removeAt(index);
    document.removeListener(_onDocumentChanged);
    document.dispose();
    if (index < activeIndex) activeIndex--;
    if (activeIndex >= _documents.length) activeIndex = _documents.length - 1;
    notifyListeners();
  }

  Future<void> saveActive({String? path}) =>
      activeDocument.save(savePath: path);

  void toggleExplorer() {
    explorerVisible = !explorerVisible;
    notifyListeners();
  }

  void toggleBottomPanel() {
    bottomPanelVisible = !bottomPanelVisible;
    notifyListeners();
  }

  void _addDocument(EditorDocument document) {
    document.addListener(_onDocumentChanged);
    _documents.add(document);
    activeIndex = _documents.length - 1;
    notifyListeners();
  }

  void _onDocumentChanged() => notifyListeners();

  @override
  void dispose() {
    for (final document in _documents) {
      document.removeListener(_onDocumentChanged);
      document.dispose();
    }
    super.dispose();
  }
}
