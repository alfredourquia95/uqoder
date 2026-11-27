import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:uqoder/src/workspace/workspace_repository.dart';

void main() {
  late Directory temporary;
  const repository = WorkspaceRepository();

  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('uqoder-repository-');
  });

  tearDown(() async {
    if (await temporary.exists()) await temporary.delete(recursive: true);
  });

  test(
    'lista carpetas antes que archivos y ordena sin distinguir mayúsculas',
    () async {
      await File(p.join(temporary.path, 'zeta.txt')).writeAsString('z');
      await File(p.join(temporary.path, 'Alpha.txt')).writeAsString('a');
      await Directory(p.join(temporary.path, 'lib')).create();

      final entries = await repository.list(temporary.path);

      expect(entries.map((entry) => entry.name), [
        'lib',
        'Alpha.txt',
        'zeta.txt',
      ]);
      expect(entries.first.isDirectory, isTrue);
    },
  );

  test('crea archivos sin permitir traversal ni sobrescritura', () async {
    final entry = await repository.createFile(temporary.path, 'script.sh');
    expect(await File(entry.path).exists(), isTrue);
    expect(
      () => repository.createFile(temporary.path, 'script.sh'),
      throwsA(isA<FileSystemException>()),
    );
    expect(
      () => repository.childPath(temporary.path, '../fuera'),
      throwsArgumentError,
    );
    expect(
      () => repository.childPath(temporary.path, 'a/b'),
      throwsArgumentError,
    );
  });

  test('guarda Unicode de forma atómica y no deja temporales', () async {
    final path = p.join(temporary.path, 'mensaje.txt');
    await File(path).writeAsString('antes');

    await repository.saveText(path, 'Hola, Linux 🦀\n');

    expect(await File(path).readAsString(), 'Hola, Linux 🦀\n');
    final names = await Directory(temporary.path)
        .list()
        .map((entry) => p.basename(entry.path))
        .toList();
    expect(names.where((name) => name.contains('.uqoder-')), isEmpty);
  });

  test('rechaza binarios y archivos que exceden el límite', () async {
    final binary = File(p.join(temporary.path, 'imagen.bin'));
    await binary.writeAsBytes([0x41, 0x00, 0x42]);
    expect(() => repository.readText(binary.path), throwsFormatException);

    final large = File(p.join(temporary.path, 'grande.txt'));
    final random = await File(large.path).open(mode: FileMode.write);
    await random.truncate(WorkspaceRepository.maxDocumentBytes + 1);
    await random.close();
    expect(() => repository.readText(large.path), throwsFormatException);
  });
}
