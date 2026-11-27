import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

final class WorkspaceEntry {
  const WorkspaceEntry({
    required this.path,
    required this.name,
    required this.isDirectory,
  });

  final String path;
  final String name;
  final bool isDirectory;
}

/// Disk access for one workspace. Symbolic links are not followed so navigation
/// cannot accidentally escape the selected root.
final class WorkspaceRepository {
  const WorkspaceRepository();

  static const maxDocumentBytes = 4 * 1024 * 1024;

  Future<List<WorkspaceEntry>> list(String directory) async {
    final entries = <WorkspaceEntry>[];
    await for (final entity in Directory(directory).list(followLinks: false)) {
      final type = await FileSystemEntity.type(entity.path, followLinks: false);
      if (type == FileSystemEntityType.link ||
          type == FileSystemEntityType.notFound) {
        continue;
      }
      entries.add(
        WorkspaceEntry(
          path: p.canonicalize(entity.path),
          name: p.basename(entity.path),
          isDirectory: type == FileSystemEntityType.directory,
        ),
      );
    }
    entries.sort((left, right) {
      if (left.isDirectory != right.isDirectory) {
        return left.isDirectory ? -1 : 1;
      }
      return left.name.toLowerCase().compareTo(right.name.toLowerCase());
    });
    return entries;
  }

  Future<String> readText(String path) async {
    final file = File(path);
    final length = await file.length();
    if (length > maxDocumentBytes) {
      throw const FormatException('El archivo supera el límite de 4 MiB.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.contains(0)) {
      throw const FormatException('El archivo parece binario, no texto UTF-8.');
    }
    return utf8.decode(bytes);
  }

  Future<WorkspaceEntry> createFile(String parent, String name) async {
    final path = childPath(parent, name);
    await File(path).create(exclusive: true);
    return WorkspaceEntry(path: path, name: name, isDirectory: false);
  }

  Future<WorkspaceEntry> createDirectory(String parent, String name) async {
    final path = childPath(parent, name);
    await Directory(path).create();
    return WorkspaceEntry(path: path, name: name, isDirectory: true);
  }

  String childPath(String parent, String name) {
    final candidate = name.trim();
    if (candidate.isEmpty ||
        candidate == '.' ||
        candidate == '..' ||
        candidate.contains('/') ||
        candidate.contains('\\') ||
        candidate.contains('\u0000')) {
      throw ArgumentError.value(name, 'name', 'Nombre de archivo no válido');
    }
    return p.canonicalize(p.join(parent, candidate));
  }

  Future<void> saveText(String path, String text) async {
    final temporary = File(
      p.join(
        p.dirname(path),
        '.${p.basename(path)}.uqoder-$pid-'
        '${DateTime.now().microsecondsSinceEpoch}.tmp',
      ),
    );
    try {
      await temporary.writeAsBytes(utf8.encode(text), flush: true);
      await temporary.rename(path);
    } finally {
      if (await temporary.exists()) {
        await temporary.delete();
      }
    }
  }
}
