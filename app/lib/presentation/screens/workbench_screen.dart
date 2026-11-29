import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../application/workbench_controller.dart';
import '../../domain/entities/terminal_state.dart';
import '../components/activity_bar.dart';
import '../components/command_palette.dart';
import '../components/editor_pane.dart';
import '../components/editor_tabs.dart';
import '../components/extra_keys_row.dart';
import '../components/file_tree.dart';
import '../components/mac_terminal_chrome.dart';
import '../components/status_bar.dart';
import '../components/terminal_pane.dart';
import '../components/workbench_shell.dart';
import '../design_system/uqoder_tokens.dart';

/// Pantalla principal del workbench.
///
/// Es el único sitio donde se conectan los controladores de aplicación con los
/// widgets puros de presentación: aquí se pintan los modelos, se lanzan los
/// diálogos (crear archivo/carpeta, confirmar descarte) y se muestran los
/// avisos. Toda la lógica de estado vive en los controladores.
class WorkbenchScreen extends StatefulWidget {
  const WorkbenchScreen({required this.controller, super.key});

  final WorkbenchController controller;

  @override
  State<WorkbenchScreen> createState() => _WorkbenchScreenState();
}

class _WorkbenchScreenState extends State<WorkbenchScreen> {
  bool _paletteOpen = false;
  bool _softKeyboard = false;

  /// Registro simple de los comandos enviados al terminal desde «Guardar y
  /// ejecutar», visible en la pestaña SALIDA del panel inferior.
  final List<String> _runLog = [];

  WorkbenchController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _c.addListener(_onModelChanged);
    // Carga el árbol del workspace y abre la sesión PTY una sola vez.
    _c.initialize();
  }

  @override
  void dispose() {
    _c.removeListener(_onModelChanged);
    super.dispose();
  }

  void _onModelChanged() {
    if (mounted) setState(() {});
  }

  /// Cierra una pestaña; si el documento tiene cambios sin guardar, pide
  /// confirmación antes de descartarlos.
  Future<void> _onCloseTab(int index) async {
    final document = _c.documents.documents[index];
    if (document.isDirty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Descartar cambios'),
          content: Text(
            '«${document.name}» tiene cambios sin guardar. ¿Cerrar de todos '
            'modos y perderlos?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Descartar'),
            ),
          ],
        ),
      );
      if (discard != true) return;
    }
    _c.documents.closeDocument(document.path);
  }

  /// Diálogo reutilizable para crear un archivo o una carpeta con nombre.
  Future<void> _promptCreate({required bool isFile}) async {
    final nameController = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isFile ? 'Nuevo archivo' : 'Nueva carpeta'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Nombre',
            hintText: isFile ? 'main.dart' : 'lib',
          ),
          onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(nameController.text.trim()),
            child: const Text('Crear'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    final ok = isFile
        ? await _c.documents.createFile(name)
        : await _c.documents.createDirectory(name);
    if (!ok && mounted && _c.documents.error != null) {
      _showMessage(_c.documents.error!, isError: true);
    }
  }

  /// Ejecuta «Guardar y ejecutar» y comunica el resultado.
  Future<void> _runActive() async {
    final result = await _c.runActive();
    if (result == null) return;
    if (result.ok && result.command != null) {
      setState(() => _runLog.add(result.command!.shellLine));
    } else if (!result.ok && result.error != null) {
      _showMessage(result.error!, isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: UqoderType.ui.copyWith(
            color: isError ? UqoderColors.error : UqoderColors.text,
          ),
        ),
      ),
    );
  }

  /// Navega el explorador al segmento `i` de los breadcrumbs.
  void _onBreadcrumbTap(int segment) {
    final segments = _c.breadcrumbPath.split('/');
    final target = p.joinAll([_c.documents.root, ...segments.take(segment + 1)]);
    _c.documents.navigateToDirectory(target);
  }

  /// Ejecuta un comando de la paleta; los que necesitan diálogo se tratan aquí.
  Future<void> _executePaletteCommand(String id) async {
    setState(() => _paletteOpen = false);
    switch (id) {
      case 'workbench.newFile':
        await _promptCreate(isFile: true);
      case 'workbench.newFolder':
        await _promptCreate(isFile: false);
      case 'document.close':
        final index = _c.activeDocumentIndex;
        if (index >= 0) await _onCloseTab(index);
      default:
        await _c.executeCommand(id);
    }
  }

  /// Pestaña PROBLEMAS: lista los errores activos del workbench.
  Widget _problemsChild() {
    final problems = <String>[
      if (_c.documents.error != null) _c.documents.error!,
      if (_c.terminal.status == TerminalStatus.error)
        _c.terminal.error ?? 'Error del terminal.',
    ];
    if (problems.isEmpty) {
      return _panelPlaceholder(
        icon: Icons.check_circle_outline,
        color: UqoderColors.ok,
        message: 'Sin problemas detectados.',
      );
    }
    return ListView.builder(
      itemCount: problems.length,
      itemBuilder: (context, index) => ListTile(
        leading: const Icon(Icons.error_outline, color: UqoderColors.error),
        title: Text(
          problems[index],
          style: UqoderType.ui.copyWith(color: UqoderColors.text),
        ),
      ),
    );
  }

  /// Pestaña SALIDA: muestra los comandos ejecutados con «Guardar y ejecutar».
  Widget _outputChild() {
    if (_runLog.isEmpty) {
      return _panelPlaceholder(
        icon: Icons.terminal_outlined,
        color: UqoderColors.muted,
        message: 'Aún no se ha ejecutado ningún comando.',
      );
    }
    return ListView.builder(
      itemCount: _runLog.length,
      itemBuilder: (context, index) => ListTile(
        leading: const Icon(Icons.play_arrow, color: UqoderColors.accent),
        title: Text(
          _runLog[index],
          style: UqoderType.codeSmall.copyWith(color: UqoderColors.text),
        ),
      ),
    );
  }

  Widget _panelPlaceholder({
    required IconData icon,
    required Color color,
    required String message,
  }) {
    return ColoredBox(
      color: UqoderColors.bg2,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: UqoderSpace.x2),
            Text(
              message,
              style: UqoderType.ui.copyWith(color: UqoderColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _c;
    final documents = controller.documents;

    final shell = WorkbenchShell(
      activityItems: const [
        ActivityItem(id: 'files', icon: Icons.folder_outlined, label: 'Archivos'),
        ActivityItem(id: 'editor', icon: Icons.code, label: 'Editor'),
        ActivityItem(id: 'terminal', icon: Icons.terminal, label: 'Terminal'),
      ],
      activeSection: controller.activeSection,
      onSectionSelected: (section, {activityBarLayout = true}) =>
          controller.selectSection(section, activityBarLayout: activityBarLayout),
      sidebarWidth: controller.sidebarWidth,
      sidebarCollapsed: controller.sidebarCollapsed,
      onSidebarResize: controller.setSidebarWidth,
      onToggleSidebar: controller.toggleSidebar,
      sidebarChild: FileTree(
        nodes: documents.treeNodes,
        onOpen: documents.openNode,
        onCreateFile: () => _promptCreate(isFile: true),
        onCreateDir: () => _promptCreate(isFile: false),
      ),
      breadcrumbsPath: controller.breadcrumbPath,
      onBreadcrumbTap: _onBreadcrumbTap,
      headerActions: [
        IconButton(
          tooltip: 'Guardar (Ctrl+S)',
          onPressed: () => controller.executeCommand('document.save'),
          icon: const Icon(Icons.save_outlined),
        ),
        IconButton(
          tooltip: 'Guardar y ejecutar (Ctrl+R)',
          onPressed: controller.canRunActive ? _runActive : null,
          icon: const Icon(Icons.play_circle_outline),
        ),
        IconButton(
          tooltip: 'Reiniciar terminal',
          onPressed: () => controller.executeCommand('terminal.restart'),
          icon: const Icon(Icons.restart_alt),
        ),
        IconButton(
          tooltip: 'Mostrar u ocultar panel lateral',
          onPressed: controller.toggleSidebar,
          icon: const Icon(Icons.view_sidebar_outlined),
        ),
      ],
      onOpenPalette: () => setState(() => _paletteOpen = true),
      tabsChild: EditorTabs(
        tabs: documents.documents,
        activeIndex: controller.activeDocumentIndex < 0
            ? 0
            : controller.activeDocumentIndex,
        onSelect: (index) =>
            controller.selectDocument(documents.documents[index].path),
        onClose: _onCloseTab,
      ),
      editorChild: EditorPane(
        document: controller.activeDocument,
        onChanged: documents.updateText,
        onCursor: documents.updateCursor,
        onSave: () => controller.executeCommand('document.save'),
        onRun: controller.canRunActive ? _runActive : null,
      ),
      extraKeysRow: ExtraKeysRow(
        onKey: controller.terminal.writeUserInput,
        onToggleKeyboard: () => setState(() => _softKeyboard = !_softKeyboard),
      ),
      bottomVisible: controller.bottomPanelVisible,
      bottomTabs: const ['TERMINAL', 'PROBLEMAS', 'SALIDA'],
      bottomActiveIndex: switch (controller.bottomPanelTab) {
        BottomPanelTab.terminal => 0,
        BottomPanelTab.problems => 1,
        BottomPanelTab.output => 2,
      },
      bottomHeight: controller.bottomPanelHeight,
      bottomChildren: [
        Column(
          children: [
            MacTerminalChrome(
              title: 'Terminal',
              activeTab: switch (controller.bottomPanelTab) {
                BottomPanelTab.terminal => 'TERMINAL',
                BottomPanelTab.problems => 'PROBLEMAS',
                BottomPanelTab.output => 'SALIDA',
              },
              onClose: controller.toggleBottomPanel,
              onMinimize: controller.toggleBottomPanel,
              onMaximize: () => controller.setBottomPanelHeight(
                controller.bottomPanelVisible &&
                        controller.bottomPanelHeight >= UqoderSizes.bottomMax
                    ? UqoderSizes.bottomMin + 40
                    : UqoderSizes.bottomMax,
              ),
            ),
            Expanded(
              child: TerminalPane(
                terminal: controller.terminal.terminal,
                onInput: controller.terminal.writeUserInput,
                status: controller.terminal.status,
                error: controller.terminal.error,
                softKeyboard: _softKeyboard,
                onToggleSoftKeyboard: () =>
                    setState(() => _softKeyboard = !_softKeyboard),
              ),
            ),
          ],
        ),
        _problemsChild(),
        _outputChild(),
      ],
      onBottomTabSelected: (index) => controller.selectBottomTab(
        switch (index) {
          0 => BottomPanelTab.terminal,
          1 => BottomPanelTab.problems,
          _ => BottomPanelTab.output,
        },
      ),
      onBottomResize: controller.setBottomPanelHeight,
      onBottomClose: controller.toggleBottomPanel,
      statusChild: StatusBar(model: controller.status),
    );

    return CallbackShortcuts(
      bindings: {
        // Ctrl+P abre la paleta de comandos desde cualquier parte del workbench.
        const SingleActivator(LogicalKeyboardKey.keyP, control: true): () =>
            setState(() => _paletteOpen = true),
      },
      child: Focus(
        child: Scaffold(
          backgroundColor: UqoderColors.bg0,
          body: Stack(
            children: [
              shell,
              if (_paletteOpen)
                CommandPalette(
                  commands: controller.commands,
                  onExecute: _executePaletteCommand,
                  onDismiss: () => setState(() => _paletteOpen = false),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
