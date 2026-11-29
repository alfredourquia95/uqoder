import 'package:flutter_test/flutter_test.dart';
import 'package:uqoder/application/document_controller.dart';
import 'package:uqoder/application/terminal_controller.dart';
import 'package:uqoder/application/usecases/open_document.dart';
import 'package:uqoder/application/usecases/save_and_run.dart';
import 'package:uqoder/application/usecases/save_document.dart';
import 'package:uqoder/application/workbench_controller.dart';

import 'fakes.dart';

/// Pruebas del [WorkbenchController] sobre puertos falsos centradas en
/// `selectSection`: en layout con barra de actividades los botones actúan
/// como toggles reales de panel; en layout estrecho solo cambia el enum.
void main() {
  late FakeWorkspacePort workspace;
  late FakeTerminalPort terminalPort;
  late WorkbenchController controller;

  setUp(() {
    workspace = FakeWorkspacePort()..directories.add('/ws');
    terminalPort = FakeTerminalPort();
    controller = WorkbenchController(
      documents: DocumentController(
        workspace: workspace,
        root: '/ws',
        openDocument: OpenDocument(workspace),
        saveDocument: SaveDocument(workspace),
      ),
      terminal: TerminalController(port: terminalPort, cwd: '/ws'),
      saveAndRun: SaveAndRun(
        workspace: workspace,
        terminal: terminalPort,
        interpreterAvailable: (_) async => true,
      ),
    );
  });

  tearDown(() => controller.dispose());

  test('layout ancho: «Archivos» muestra y oculta la barra lateral', () {
    expect(controller.sidebarCollapsed, isFalse);
    controller.selectSection(WorkbenchSection.files);
    expect(controller.activeSection, WorkbenchSection.files);
    expect(controller.sidebarCollapsed, isFalse);

    // Re-tocar la misma sección la oculta (toggle real).
    controller.selectSection(WorkbenchSection.files);
    expect(controller.sidebarCollapsed, isTrue);

    // Y vuelve a aparecer al tocar de nuevo.
    controller.selectSection(WorkbenchSection.files);
    expect(controller.sidebarCollapsed, isFalse);
    expect(controller.activeSection, WorkbenchSection.files);
  });

  test('layout ancho: «Terminal» muestra y oculta el panel inferior', () {
    // Estado inicial: sección terminal activa y panel visible → el primer
    // toque lo oculta (toggle real).
    expect(controller.activeSection, WorkbenchSection.terminal);
    expect(controller.bottomPanelVisible, isTrue);

    controller.selectSection(WorkbenchSection.terminal);
    expect(controller.bottomPanelVisible, isFalse);

    controller.selectSection(WorkbenchSection.terminal);
    expect(controller.bottomPanelVisible, isTrue);
    expect(controller.bottomPanelTab, BottomPanelTab.terminal);
    expect(controller.activeSection, WorkbenchSection.terminal);
  });

  test('layout ancho: «Editor» solo cambia la sección activa', () {
    controller.selectSection(WorkbenchSection.editor);
    expect(controller.activeSection, WorkbenchSection.editor);
    expect(controller.sidebarCollapsed, isFalse);
    expect(controller.bottomPanelVisible, isTrue);
  });

  test('layout estrecho: selectSection solo decide el panel visible', () {
    controller.selectSection(WorkbenchSection.terminal, activityBarLayout: false);
    expect(controller.activeSection, WorkbenchSection.terminal);
    // No toca la visibilidad de paneles: en estrecho manda el enum.
    expect(controller.bottomPanelVisible, isTrue);

    controller.selectSection(WorkbenchSection.terminal, activityBarLayout: false);
    expect(controller.activeSection, WorkbenchSection.terminal);
  });
}
