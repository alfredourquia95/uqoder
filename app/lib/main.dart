import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'application/document_controller.dart';
import 'application/terminal_controller.dart';
import 'application/usecases/open_document.dart';
import 'application/usecases/save_and_run.dart';
import 'application/usecases/save_document.dart';
import 'application/workbench_controller.dart';
import 'infrastructure/ffi_terminal_adapter.dart';
import 'infrastructure/io_workspace_adapter.dart';
import 'infrastructure/process_interpreter_checker.dart';
import 'presentation/design_system/uqoder_theme.dart';
import 'presentation/screens/workbench_screen.dart';

/// Punto de entrada.
///
/// Aquí ocurre toda la inyección de dependencias, en este orden:
/// adapters (infrastructure) → casos de uso → controladores (application) →
/// pantalla (presentation). Ninguna capa inferior conoce a las superiores.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final root = await _resolveWorkspace();

  // Infrastructure: implementaciones concretas de los puertos del dominio.
  final workspace = IoWorkspaceAdapter();
  final terminalPort = FfiTerminalAdapter();
  final interpreterChecker = ProcessInterpreterChecker();

  // Application: casos de uso y controladores sobre los puertos.
  final documents = DocumentController(
    workspace: workspace,
    root: root,
    openDocument: OpenDocument(workspace),
    saveDocument: SaveDocument(workspace),
  );
  final terminal = TerminalController(port: terminalPort, cwd: root);
  final workbench = WorkbenchController(
    documents: documents,
    terminal: terminal,
    saveAndRun: SaveAndRun(
      workspace: workspace,
      terminal: terminalPort,
      interpreterAvailable: interpreterChecker.isAvailable,
    ),
  );

  runApp(UqoderApp(controller: workbench));
}

/// Raíz del widget: solo monta el tema y la pantalla principal.
final class UqoderApp extends StatelessWidget {
  const UqoderApp({required this.controller, super.key});

  final WorkbenchController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'uqoder',
      debugShowCheckedModeBanner: false,
      theme: UqoderTheme.dark,
      home: WorkbenchScreen(controller: controller),
    );
  }
}

/// Resuelve la carpeta raíz del workspace: `UQODER_WORKSPACE` si está definida,
/// el documentos de la app en Android, o el directorio actual en escritorio.
Future<String> _resolveWorkspace() async {
  final configured = Platform.environment['UQODER_WORKSPACE'];
  final directory = configured != null && configured.trim().isNotEmpty
      ? Directory(configured)
      : Platform.isAndroid
      ? Directory(
          p.join((await getApplicationDocumentsDirectory()).path, 'workspace'),
        )
      : Directory.current;
  await directory.create(recursive: true);
  return directory.absolute.path;
}
