import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:uqoder/src/native/document_backend.dart';
import 'package:uqoder/src/state/workbench_controller.dart';

void main() {
  group('MemoryDocumentBackend', () {
    test('edits bump revision and mark the document dirty', () {
      final backend = MemoryDocumentBackend('hola');
      expect(backend.isDirty, isFalse);
      expect(backend.revision, 0);

      backend.replaceAll('hola mundo');

      expect(backend.text, 'hola mundo');
      expect(backend.revision, 1);
      expect(backend.isDirty, isTrue);
      expect(backend.lengthBytes, 'hola mundo'.length);
      expect(backend.lineCount, 1);
    });

    test('markSaved clears the dirty flag without changing revision', () {
      final backend = MemoryDocumentBackend('a');
      backend.replaceAll('b');
      backend.markSaved();

      expect(backend.isDirty, isFalse);
      expect(backend.revision, 1);
    });

    test('multi-line text reports the right line count', () {
      final backend = MemoryDocumentBackend('uno\ndos\ntres');
      expect(backend.lineCount, 3);
    });

    test('disposed backend rejects further access', () {
      final backend = MemoryDocumentBackend('x');
      backend.dispose();
      expect(() => backend.text, throwsStateError);
      expect(() => backend.replaceAll('y'), throwsStateError);
    });
  });

  group('EditorDocument', () {
    test('typing through the controller updates the backend', () {
      final document = EditorDocument(
        name: 'test.rs',
        text: 'fn main() {}',
        backend: MemoryDocumentBackend('fn main() {}'),
      );

      document.controller.text = 'fn main() { println!("hi"); }';

      expect(document.text, contains('println!'));
      expect(document.isDirty, isTrue);
      expect(document.revision, 1);
      document.dispose();
    });

    test('save without a path throws SavePathRequiredException', () async {
      final document = EditorDocument(
        name: 'untitled.rs',
        backend: MemoryDocumentBackend(''),
      );
      await expectLater(
        document.save(),
        throwsA(isA<SavePathRequiredException>()),
      );
      document.dispose();
    });

    test('save writes the file and clears the dirty flag', () async {
      final dir = await Directory.systemTemp.createTemp('uqoder_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      final target = '${dir.path}/out.rs';

      final document = EditorDocument(
        name: 'untitled.rs',
        text: 'let x = 1;',
        backend: MemoryDocumentBackend('let x = 1;'),
      );
      document.controller.text = 'let x = 2;';
      await document.save(savePath: target);

      expect(await File(target).readAsString(), 'let x = 2;');
      expect(document.path, target);
      expect(document.name, 'out.rs');
      expect(document.isDirty, isFalse);
      document.dispose();
    });
  });

  group('WorkbenchController', () {
    test('starts with one welcome document active', () {
      final controller = WorkbenchController();
      addTearDown(controller.dispose);

      expect(controller.documents, hasLength(1));
      expect(controller.activeIndex, 0);
      expect(controller.activeDocument.name, 'welcome.rs');
    });

    test('newDocument adds and activates an untitled document', () {
      final controller = WorkbenchController();
      addTearDown(controller.dispose);

      controller.newDocument();
      controller.newDocument();

      expect(controller.documents, hasLength(3));
      expect(controller.activeIndex, 2);
      expect(controller.activeDocument.name, 'untitled-2.rs');
    });

    test('closeDocument keeps a valid active index', () {
      final controller = WorkbenchController();
      addTearDown(controller.dispose);

      controller.newDocument();
      controller.newDocument();
      controller.selectDocument(0);
      controller.closeDocument(2);

      expect(controller.documents, hasLength(2));
      expect(controller.activeIndex, 0);

      controller.closeDocument(0);
      expect(controller.documents, hasLength(1));
      expect(controller.activeIndex, 0);
    });

    test('the last document cannot be closed', () {
      final controller = WorkbenchController();
      addTearDown(controller.dispose);

      controller.closeDocument(0);
      expect(controller.documents, hasLength(1));
    });

    test(
      'openEntry focuses an already open document instead of duplicating it',
      () async {
        final dir = await Directory.systemTemp.createTemp('uqoder_ws');
        addTearDown(() => dir.deleteSync(recursive: true));
        final file = File('${dir.path}/a.rs')..writeAsStringSync('// a');

        final controller = WorkbenchController();
        addTearDown(controller.dispose);
        await controller.openWorkspace(dir.path);
        await controller.openEntry(
          WorkspaceFile(path: file.path, name: 'a.rs', isDirectory: false),
        );
        await controller.openEntry(
          WorkspaceFile(path: file.path, name: 'a.rs', isDirectory: false),
        );

        expect(controller.documents, hasLength(2));
        expect(controller.activeDocument.path, file.path);
      },
    );
  });
}
