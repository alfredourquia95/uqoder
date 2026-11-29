import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../domain/entities/command.dart';
import '../domain/entities/document.dart';
import '../domain/entities/status_model.dart';
import '../domain/entities/terminal_state.dart';
import 'document_controller.dart';
import 'terminal_controller.dart';
import 'usecases/save_and_run.dart';

/// Zonas principales del workbench.
enum WorkbenchSection { terminal, files, editor }

/// Pestañas del panel inferior.
enum BottomPanelTab { terminal, problems, output }

/// Compone los controladores de documentos y terminal y expone el modelo que
/// consume la pantalla.
///
/// Es la única capa que conoce ambos mundos. La UI no llama directamente a los
/// puertos: pide acciones a este controlador y recibe modelos inmutables.
final class WorkbenchController extends ChangeNotifier {
  WorkbenchController({
    required this.documents,
    required this.terminal,
    required this.saveAndRun,
  }) {
    documents.addListener(_notify);
    terminal.addListener(_notify);
  }

  final DocumentController documents;
  final TerminalController terminal;
  final SaveAndRun saveAndRun;

  WorkbenchSection activeSection = WorkbenchSection.terminal;
  BottomPanelTab bottomPanelTab = BottomPanelTab.terminal;
  bool bottomPanelVisible = true;
  bool sidebarCollapsed = false;
  double sidebarWidth = 260;
  double bottomPanelHeight = 260;

  bool _disposed = false;

  Document? get activeDocument => documents.activeDocument;
  int get activeDocumentIndex {
    final active = activeDocument;
    if (active == null) return -1;
    return documents.documents.indexWhere(
      (document) => document.path == active.path,
    );
  }

  /// Ruta que muestran los breadcrumbs, relativa al workspace.
  String get breadcrumbPath {
    final path = activeDocument?.path ?? documents.currentDirectory;
    final relative = p.relative(path, from: documents.root);
    return relative == '.' ? documents.workspaceName : relative;
  }

  /// Modelo de la barra de estado. Los diagnósticos aún no existen; los
  /// errores del terminal sí se reflejan para no ocultar fallos reales.
  StatusModel get status {
    return StatusModel(
      gitLabel: null,
      errors: terminal.status == TerminalStatus.error ? 1 : 0,
      warnings: 0,
      line: documents.cursorLine,
      column: documents.cursorColumn,
      language: languageLabelForPath(activeDocument?.path),
    );
  }

  /// Comandos disponibles en la paleta. Los que abren diálogos se interceptan
  /// en la pantalla; el resto se despacha aquí.
  List<Command> get commands => const [
    Command(
      id: 'workbench.newFile',
      title: 'Nuevo archivo',
      subtitle: 'Crear un archivo en la carpeta actual',
      shortcut: 'Ctrl+N',
      keywords: ['crear', 'file', 'archivo'],
    ),
    Command(
      id: 'workbench.newFolder',
      title: 'Nueva carpeta',
      subtitle: 'Crear una carpeta en la carpeta actual',
      keywords: ['crear', 'folder', 'directorio'],
    ),
    Command(
      id: 'document.save',
      title: 'Guardar',
      subtitle: 'Escribir el documento activo en disco',
      shortcut: 'Ctrl+S',
      keywords: ['save', 'guardar'],
    ),
    Command(
      id: 'document.run',
      title: 'Guardar y ejecutar',
      subtitle: 'Guardar y enviar el comando al terminal',
      shortcut: 'Ctrl+R',
      keywords: ['run', 'ejecutar', 'play'],
    ),
    Command(
      id: 'document.close',
      title: 'Cerrar documento',
      subtitle: 'Cerrar la pestaña activa',
      keywords: ['close', 'cerrar'],
    ),
    Command(
      id: 'terminal.restart',
      title: 'Reiniciar terminal',
      subtitle: 'Cerrar y abrir una sesión PTY nueva',
      keywords: ['restart', 'reiniciar', 'shell'],
    ),
    Command(
      id: 'view.terminal',
      title: 'Mostrar terminal',
      subtitle: 'Ir a la vista del terminal',
      keywords: ['terminal', 'shell'],
    ),
    Command(
      id: 'view.files',
      title: 'Mostrar archivos',
      subtitle: 'Ir al explorador del workspace',
      keywords: ['files', 'archivos', 'explorador'],
    ),
    Command(
      id: 'view.editor',
      title: 'Mostrar editor',
      subtitle: 'Ir al documento activo',
      keywords: ['editor', 'código'],
    ),
    Command(
      id: 'view.toggleSidebar',
      title: 'Alternar barra lateral',
      subtitle: 'Mostrar u ocultar el explorador',
      keywords: ['sidebar', 'barra', 'lateral'],
    ),
    Command(
      id: 'view.problems',
      title: 'Mostrar problemas',
      subtitle: 'Abrir la pestaña de problemas',
      keywords: ['problems', 'problemas', 'diagnósticos'],
    ),
    Command(
      id: 'view.output',
      title: 'Mostrar salida',
      subtitle: 'Abrir la pestaña de salida',
      keywords: ['output', 'salida'],
    ),
  ];

  /// Arranca el árbol de archivos y la sesión PTY en paralelo.
  Future<void> initialize() async {
    await Future.wait([documents.initialize(), terminal.start()]);
  }

  /// Acciones que no necesitan un diálogo de la pantalla.
  Future<void> executeCommand(String id) async {
    switch (id) {
      case 'document.save':
        await documents.saveActive();
        break;
      case 'document.run':
        await runActive();
        break;
      case 'terminal.restart':
        await terminal.restart();
        break;
      case 'view.terminal':
        selectSection(WorkbenchSection.terminal);
        break;
      case 'view.files':
        selectSection(WorkbenchSection.files);
        break;
      case 'view.editor':
        selectSection(WorkbenchSection.editor);
        break;
      case 'view.toggleSidebar':
        toggleSidebar();
        break;
      case 'view.problems':
        showBottomPanel(BottomPanelTab.problems);
        break;
      case 'view.output':
        showBottomPanel(BottomPanelTab.output);
        break;
      default:
        break;
    }
  }

  /// Guarda y ejecuta el documento activo.
  ///
  /// La escritura ocurre dentro de [SaveAndRun]; si el caso de uso devuelve
  /// cualquier resultado, el archivo ya se persistió y se marca como guardado.
  Future<SaveAndRunResult?> runActive() async {
    final document = activeDocument;
    if (document == null) return null;
    try {
      final result = await saveAndRun(document);
      documents.markSaved(document);
      if (result.ok) {
        activeSection = WorkbenchSection.terminal;
        bottomPanelTab = BottomPanelTab.terminal;
        bottomPanelVisible = true;
        _notify();
      }
      return result;
    } on Object catch (exception) {
      return SaveAndRunResult.failure('No se pudo ejecutar: $exception');
    }
  }

  bool get canRunActive => runCommandForPath(activeDocument?.path ?? '') != null;

  /// Selecciona la sección activa.
  ///
  /// En los layouts con barra de actividades (ancho y medio) los botones
  /// actúan como **toggles reales**: «Archivos» muestra u oculta la barra
  /// lateral y «Terminal» muestra u oculta el panel inferior. En layout
  /// estrecho ([activityBarLayout] a false) el enum decide qué panel se ve.
  void selectSection(WorkbenchSection section, {bool activityBarLayout = true}) {
    if (activityBarLayout) {
      switch (section) {
        case WorkbenchSection.files:
          if (activeSection == WorkbenchSection.files && !sidebarCollapsed) {
            sidebarCollapsed = true;
          } else {
            activeSection = WorkbenchSection.files;
            sidebarCollapsed = false;
          }
        case WorkbenchSection.terminal:
          if (activeSection == WorkbenchSection.terminal && bottomPanelVisible) {
            bottomPanelVisible = false;
          } else {
            activeSection = WorkbenchSection.terminal;
            bottomPanelTab = BottomPanelTab.terminal;
            bottomPanelVisible = true;
          }
        case WorkbenchSection.editor:
          activeSection = WorkbenchSection.editor;
      }
    } else {
      activeSection = section;
    }
    _notify();
  }

  void selectDocument(String path) {
    documents.selectDocument(path);
    activeSection = WorkbenchSection.editor;
    _notify();
  }

  void toggleSidebar() {
    sidebarCollapsed = !sidebarCollapsed;
    _notify();
  }

  void setSidebarWidth(double width) {
    final next = width.clamp(180.0, 420.0);
    if (sidebarWidth == next) return;
    sidebarWidth = next;
    _notify();
  }

  void setBottomPanelHeight(double height) {
    final next = height.clamp(120.0, 520.0);
    if (bottomPanelHeight == next) return;
    bottomPanelHeight = next;
    _notify();
  }

  void selectBottomTab(BottomPanelTab tab) {
    if (bottomPanelTab == tab && bottomPanelVisible) return;
    bottomPanelTab = tab;
    bottomPanelVisible = true;
    _notify();
  }

  void showBottomPanel(BottomPanelTab tab) {
    bottomPanelTab = tab;
    bottomPanelVisible = true;
    _notify();
  }

  void toggleBottomPanel() {
    bottomPanelVisible = !bottomPanelVisible;
    _notify();
  }

  void clearError() => documents.clearError();

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    documents.removeListener(_notify);
    terminal.removeListener(_notify);
    documents.dispose();
    terminal.dispose();
    super.dispose();
  }
}

/// Etiqueta legible del lenguaje según la extensión del archivo.
String languageLabelForPath(String? path) {
  if (path == null) return 'Texto';
  final extension = path.contains('.')
      ? path.substring(path.lastIndexOf('.')).toLowerCase()
      : '';
  return switch (extension) {
    '.dart' => 'Dart',
    '.py' => 'Python',
    '.js' || '.mjs' => 'JavaScript',
    '.ts' => 'TypeScript',
    '.sh' || '.bash' => 'Shell',
    '.rb' => 'Ruby',
    '.pl' => 'Perl',
    '.rs' => 'Rust',
    '.json' => 'JSON',
    '.md' => 'Markdown',
    '.yaml' || '.yml' => 'YAML',
    '.html' => 'HTML',
    '.css' => 'CSS',
    '.c' || '.h' => 'C',
    '.cpp' || '.cc' || '.hpp' => 'C++',
    '.java' => 'Java',
    '.kt' => 'Kotlin',
    '.swift' => 'Swift',
    '.go' => 'Go',
    '.toml' => 'TOML',
    '.xml' => 'XML',
    _ => 'Texto',
  };
}
