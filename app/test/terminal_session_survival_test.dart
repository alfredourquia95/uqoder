import 'package:code_forge/code_forge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uqoder/application/document_controller.dart';
import 'package:uqoder/application/terminal_controller.dart';
import 'package:uqoder/application/usecases/open_document.dart';
import 'package:uqoder/application/usecases/save_and_run.dart';
import 'package:uqoder/application/usecases/save_document.dart';
import 'package:uqoder/application/workbench_controller.dart';
import 'package:uqoder/presentation/design_system/uqoder_theme.dart';
import 'package:uqoder/presentation/screens/workbench_screen.dart';

import 'fakes.dart';

/// Construye un [WorkbenchController] completo sobre puertos falsos.
WorkbenchController buildController({
  required FakeWorkspacePort workspace,
  required FakeTerminalPort terminalPort,
}) {
  return WorkbenchController(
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
}

/// Test explícito pedido en el sprint: la sesión del terminal sobrevive a los
/// cambios de vista y de pestaña. El mismo [Terminal] (y el mismo puerto
/// abierto) se reutiliza; nunca se reabre el proceso al navegar la UI.
void main() {
  testWidgets(
    'la sesión del terminal no se recrea al cambiar de vista, pestaña o panel',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      final workspace = FakeWorkspacePort()
        ..directories.add('/ws')
        ..seedFile('/ws/hola.txt', 'hola\n');
      final terminalPort = FakeTerminalPort();
      final controller = buildController(
        workspace: workspace,
        terminalPort: terminalPort,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: UqoderTheme.dark,
          home: WorkbenchScreen(controller: controller),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // La pantalla abrió la sesión exactamente una vez.
      expect(terminalPort.openCount, 1);
      final terminal = controller.terminal.terminal;

      // Cambiar a la vista de archivos y volver al editor.
      await tester.tap(find.byIcon(Icons.folder_outlined).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byIcon(Icons.code).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Abrir la vista de terminal y cambiar entre pestañas del panel.
      await tester.tap(find.byIcon(Icons.terminal).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('PROBLEMAS'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('TERMINAL'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Ocultar y volver a mostrar el panel inferior.
      await tester.tap(find.byTooltip('Cerrar panel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      controller.showBottomPanel(BottomPanelTab.terminal);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Abrir un archivo (cambia el documento activo) y editarlo.
      await tester.tap(find.text('hola.txt').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final codeForge = tester.widget<CodeForge>(find.byType(CodeForge));
      codeForge.controller!.text = 'hola editado\n';
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(controller.activeDocument!.isDirty, isTrue);

      // Nada de esto reabrió la sesión ni recreó el parser del terminal.
      expect(terminalPort.openCount, 1, reason: 'La sesión PTY debe sobrevivir a los cambios de vista.');
      expect(identical(controller.terminal.terminal, terminal), isTrue,
          reason: 'El Terminal (scrollback incluido) debe ser el mismo objeto.');

      await drainEngineMessages(tester);
      await tester.binding.setSurfaceSize(null);
      // Desmonta el árbol antes de desechar: así la animación del cursor
      // del terminal no queda viva durante el cierre de la prueba.
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    },
  );

  testWidgets(
    'abrir el mismo archivo desde el árbol no duplica la pestaña (dedupe con code_forge)',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      final workspace = FakeWorkspacePort()
        ..directories.add('/ws')
        ..seedFile('/ws/hola.txt', 'hola\n');
      final terminalPort = FakeTerminalPort();
      final controller = buildController(
        workspace: workspace,
        terminalPort: terminalPort,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: UqoderTheme.dark,
          home: WorkbenchScreen(controller: controller),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.text('hola.txt').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('hola.txt').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(controller.documents.documents, hasLength(1));
      expect(find.byType(CodeForge), findsOneWidget);

      // Guardar desde el editor deja el documento limpio y escribe en disco.
      final codeForge = tester.widget<CodeForge>(find.byType(CodeForge));
      codeForge.controller!.text = 'hola editado\n';
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(controller.activeDocument!.isDirty, isTrue);

      final saved = await controller.documents.saveActive();
      expect(saved, isTrue);
      expect(controller.activeDocument!.isDirty, isFalse);
      expect(workspace.files['/ws/hola.txt'], 'hola editado\n');
      expect(workspace.atomicWrites, 1);

      await drainEngineMessages(tester);
      await tester.binding.setSurfaceSize(null);
      // Desmonta el árbol antes de desechar: así la animación del cursor
      // del terminal no queda viva durante el cierre de la prueba.
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    },
  );

  testWidgets(
    'cerrar una pestaña con cambios sin guardar muestra el aviso de descarte',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 800));
      final workspace = FakeWorkspacePort()
        ..directories.add('/ws')
        ..seedFile('/ws/hola.txt', 'hola\n');
      final terminalPort = FakeTerminalPort();
      final controller = buildController(
        workspace: workspace,
        terminalPort: terminalPort,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: UqoderTheme.dark,
          home: WorkbenchScreen(controller: controller),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.text('hola.txt').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final codeForge = tester.widget<CodeForge>(find.byType(CodeForge));
      codeForge.controller!.text = 'cambiado\n';
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(controller.activeDocument!.isDirty, isTrue);

      // Pulsar la X de la pestaña abre el diálogo de descarte.
      await tester.tap(find.byTooltip('Cerrar hola.txt'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Descartar cambios'), findsOneWidget);

      // Cancelar mantiene el documento abierto y dirty.
      await tester.tap(find.text('Cancelar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(controller.documents.documents, hasLength(1));
      expect(controller.activeDocument!.isDirty, isTrue);

      // Confirmar descarta y cierra la pestaña.
      await tester.tap(find.byTooltip('Cerrar hola.txt'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Descartar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(controller.documents.documents, isEmpty);
      // El contenido en disco no se tocó.
      expect(workspace.files['/ws/hola.txt'], 'hola\n');

      await drainEngineMessages(tester);
      await tester.binding.setSurfaceSize(null);
      // Desmonta el árbol antes de desechar: así la animación del cursor
      // del terminal no queda viva durante el cierre de la prueba.
      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    },
  );
}
