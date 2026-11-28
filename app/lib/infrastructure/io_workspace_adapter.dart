import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../domain/entities/file_node.dart';
import '../domain/ports/workspace_port.dart';

/// Implementación de [WorkspacePort] sobre el sistema de archivos real.
///
/// Mantiene las mismas garantías que el corte v0.1: no sigue enlaces
/// simbólicos, limita los documentos a 4 MiB y guarda con temporal + rename
/// para que un fallo no deje el archivo a medias.
final class IoWorkspaceAdapter implements WorkspacePort {
  const IoWorkspaceAdapter();

  /// Límite de lectura para evitar cargar archivos enormes en el editor.
  static const maxDocumentBytes = 4 * 1024 * 1024;

  @override
  Future<List<FileNode>> list(String path) async {
    final entries = <FileNode>[];
    await for (final entity in Directory(path).list(followLinks: false)) {
      final type = await FileSystemEntity.type(entity.path, followLinks: false);
      if (type == FileSystemEntityType.link ||
          type == FileSystemEntityType.notFound) {
        continue;
      }
      entries.add(
        FileNode(
          path: p.canonicalize(entity.path),
          name: p.basename(entity.path),
          isDirectory: type == FileSystemEntityType.directory,
        ),
      );
    }

    // Carpetas primero y, dentro de cada grupo, orden alfabético sin distinguir
    // mayúsculas. El árbol y el explorador comparten este orden.
    entries.sort((left, right) {
      if (left.isDirectory != right.isDirectory) {
        return left.isDirectory ? -1 : 1;
      }
      return left.name.toLowerCase().compareTo(right.name.toLowerCase());
    });
    return entries;
  }

  @override
  Future<String> readUtf8(String path) async {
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

  @override
  Future<void> writeAtomic(String path, String content) async {
    final temporary = File(
      p.join(
        p.dirname(path),
        '.${p.basename(path)}.uqoder-$pid-'
        '${DateTime.now().microsecondsSinceEpoch}.tmp',
      ),
    );
    try {
      // `flush` obliga a que los bytes lleguen al disco antes del rename.
      await temporary.writeAsBytes(utf8.encode(content), flush: true);
      await temporary.rename(path);
    } finally {
      if (await temporary.exists()) {
        await temporary.delete();
      }
    }
  }

  @override
  Future<void> createFile(String path) async {
    await File(path).create(exclusive: true);
  }

  @override
  Future<void> createDir(String path) async {
    await Directory(path).create();
  }

  @override
  Future<bool> exists(String path) {
    return FileSystemEntity.type(path, followLinks: false).then(
      (type) => type != FileSystemEntityType.notFound,
    );
  }
}
