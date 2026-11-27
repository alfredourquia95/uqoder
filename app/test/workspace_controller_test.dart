import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:uqoder/src/workspace/workspace_controller.dart';
import 'package:uqoder/src/workspace/workspace_repository.dart';

void main() {
  late Directory temporary;
  late WorkspaceController controller;

  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('uqoder-controller-');
    await File(p.join(temporary.path, 'script.sh'))
        .writeAsString('echo inicio\n');
    controller = WorkspaceController(
      root: temporary.path,
      repository: const WorkspaceRepository(),
    );
    await controller.initialize();
  });

  tearDown(() async {
    controller.dispose();
    if (await temporary.exists()) await temporary.delete(recursive: true);
  });

  test('abre una sola vez, edita una sola vez y guarda', () async {
    final entry = controller.entries.single;
    await Future.wait([
      controller.openEntry(entry),
      controller.openEntry(entry),
    ]);
    await controller.openEntry(entry);

    expect(controller.documents, hasLength(1));
    final document = controller.activeDocument!;
    var notifications = 0;
    document.addListener(() => notifications++);
    document.controller.text = 'echo cambiado 🦀\n';

    expect(notifications, 1);
    expect(document.isDirty, isTrue);
    expect(document.lineCount, 2);
    expect(await controller.saveActive(), isTrue);
    expect(document.isDirty, isFalse);
    expect(await File(document.path).readAsString(), 'echo cambiado 🦀\n');

    final countAfterSave = notifications;
    document.controller.selection = TextSelection.fromPosition(
      const TextPosition(offset: 2),
    );
    expect(notifications, countAfterSave);
  });

  test('navega y crea archivos dentro de la carpeta actual', () async {
    expect(await controller.createDirectory('proyecto'), isTrue);
    final directory = controller.entries.singleWhere(
      (entry) => entry.isDirectory,
    );
    await controller.openEntry(directory);

    expect(controller.canGoUp, isTrue);
    expect(await controller.createFile('nuevo.py'), isTrue);
    expect(controller.activeDocument?.name, 'nuevo.py');
    expect(p.dirname(controller.activeDocument!.path), directory.path);

    await controller.goUp();
    expect(controller.canGoUp, isFalse);
  });

  test('cerrar el documento activo conserva un estado válido', () async {
    await controller.createFile('uno.sh');
    await controller.createFile('dos.sh');
    final first = controller.documents.first;

    controller.selectDocument(first.path);
    controller.closeDocument(first.path);

    expect(controller.documents, hasLength(1));
    expect(controller.activeDocument, isNotNull);
    controller.closeDocument(controller.activeDocument!.path);
    expect(controller.activeDocument, isNull);
  });
}
