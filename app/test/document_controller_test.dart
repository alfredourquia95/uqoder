import 'package:flutter_test/flutter_test.dart';
import 'package:uqoder/application/document_controller.dart';
import 'package:uqoder/application/usecases/open_document.dart';
import 'package:uqoder/application/usecases/save_document.dart';

import 'fakes.dart';

/// Pruebas del [DocumentController]: deduplicación de documentos abiertos,
/// estado `dirty`, guardado atómico y confinamiento de rutas al workspace.
void main() {
  late FakeWorkspacePort workspace;
  late DocumentController controller;

  setUp(() {
    workspace = FakeWorkspacePort()
      ..directories.addAll(['/ws', '/ws/lib'])
      ..seedFile('/ws/main.dart', 'void main() {}\n')
      ..seedFile('/ws/lib/util.dart', 'int uno() => 1;\n');
    controller = DocumentController(
      workspace: workspace,
      root: '/ws',
      openDocument: OpenDocument(workspace),
      saveDocument: SaveDocument(workspace),
    );
  });

  test('initialize carga el árbol con carpetas y archivos ordenados', () async {
    await controller.initialize();
    final names = controller.treeNodes.map((node) => node.name).toList();
    expect(names, ['lib', 'main.dart']);
  });

  test('abrir el mismo archivo dos veces no duplica la pestaña (dedupe)', () async {
    await controller.initialize();
    await controller.openPath('/ws/main.dart');
    await controller.openPath('/ws/main.dart');
    expect(controller.documents, hasLength(1));
    expect(controller.activePath, '/ws/main.dart');
  });

  test('editar marca el documento como dirty y guardar lo limpia', () async {
    await controller.initialize();
    await controller.openPath('/ws/main.dart');
    final document = controller.activeDocument!;
    expect(document.isDirty, isFalse);

    controller.updateText('/ws/main.dart', 'void main() { print(1); }\n');
    expect(document.isDirty, isTrue);

    final saved = await controller.saveActive();
    expect(saved, isTrue);
    expect(document.isDirty, isFalse);
    // El guardado pasó por la escritura atómica del puerto.
    expect(workspace.atomicWrites, 1);
    expect(workspace.files['/ws/main.dart'], 'void main() { print(1); }\n');
  });

  test('updateText con el mismo texto no marca dirty ni notifica en vano', () async {
    await controller.initialize();
    await controller.openPath('/ws/main.dart');
    var notifications = 0;
    controller.addListener(() => notifications++);
    controller.updateText('/ws/main.dart', 'void main() {}\n');
    expect(notifications, 0);
    expect(controller.activeDocument!.isDirty, isFalse);
  });

  test('cerrar la pestaña activa selecciona otra', () async {
    await controller.initialize();
    await controller.openPath('/ws/main.dart');
    await controller.openPath('/ws/lib/util.dart');
    expect(controller.documents, hasLength(2));
    controller.closeDocument('/ws/lib/util.dart');
    expect(controller.documents, hasLength(1));
    expect(controller.activePath, '/ws/main.dart');
  });

  test('crear archivo confine el nombre dentro del workspace', () async {
    await controller.initialize();
    final ok = await controller.createFile('../fuera.txt');
    expect(ok, isFalse);
    expect(controller.error, isNotNull);
    expect(workspace.files.containsKey('/fuera.txt'), isFalse);
  });

  test('crear archivo válido lo crea, refresca el árbol y lo abre', () async {
    await controller.initialize();
    final ok = await controller.createFile('nuevo.dart');
    expect(ok, isTrue);
    expect(workspace.files.containsKey('/ws/nuevo.dart'), isTrue);
    expect(controller.treeNodes.any((node) => node.name == 'nuevo.dart'), isTrue);
    expect(controller.activePath, '/ws/nuevo.dart');
  });

  test('desplegar una carpeta muestra sus hijos con profundidad', () async {
    await controller.initialize();
    final lib = controller.treeNodes.firstWhere((node) => node.name == 'lib');
    await controller.openNode(lib);
    final util = controller.treeNodes.firstWhere((node) => node.name == 'util.dart');
    expect(util.depth, 1);
    expect(lib.isExpanded, isFalse); // el árbol se recalculó; comprobamos el hijo
    expect(controller.treeNodes.any((node) => node.isExpanded && node.name == 'lib'), isTrue);
  });

  test('navigateToDirectory ignora rutas fuera del root y despliega la ruta dentro', () async {
    await controller.initialize();
    await controller.navigateToDirectory('/etc');
    expect(controller.currentDirectory, '/ws');
    await controller.navigateToDirectory('/ws/lib');
    expect(controller.currentDirectory, '/ws/lib');
    // El árbol despliega «lib» y muestra su hijo.
    final lib = controller.treeNodes.firstWhere((node) => node.name == 'lib');
    expect(lib.isExpanded, isTrue);
    expect(controller.treeNodes.any((node) => node.name == 'util.dart'), isTrue);
  });
}
