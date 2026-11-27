import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../terminal/shell_command.dart';
import '../terminal/terminal_controller.dart';
import '../terminal/terminal_session.dart';
import '../workspace/workspace_controller.dart';
import '../workspace/workspace_repository.dart';
import 'editor_panel.dart';
import 'files_panel.dart';
import 'terminal_panel.dart';
import 'uqoder_theme.dart';

final class HomePage extends StatefulWidget {
  const HomePage({
    required this.workspaceRoot,
    required this.repository,
    required this.sessionFactory,
    super.key,
  });

  final String workspaceRoot;
  final WorkspaceRepository repository;
  final TerminalSessionFactory sessionFactory;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final WorkspaceController _workspace;
  late final TerminalController _terminal;
  int _section = 0;

  @override
  void initState() {
    super.initState();
    _workspace = WorkspaceController(
      root: widget.workspaceRoot,
      repository: widget.repository,
    );
    _terminal = TerminalController(
      cwd: widget.workspaceRoot,
      factory: widget.sessionFactory,
    );
    unawaited(_workspace.initialize());
    unawaited(_terminal.start());
  }

  @override
  void dispose() {
    _workspace.dispose();
    _terminal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_workspace, _terminal]),
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 840;
            final content = IndexedStack(
              index: _section,
              children: [
                TerminalPanel(controller: _terminal),
                FilesPanel(
                  controller: _workspace,
                  onOpenEntry: _openEntry,
                  onCreateFile: () => _createEntry(directory: false),
                  onCreateDirectory: () => _createEntry(directory: true),
                ),
                EditorPanel(
                  controller: _workspace,
                  onSave: _saveActive,
                  onRun: _runActive,
                  onCreateFile: () => _createEntry(directory: false),
                ),
              ],
            );
            return Scaffold(
              appBar: AppBar(
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'uqoder',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _workspace.currentRelativePath,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: UqoderColors.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Center(
                      child: _SessionIndicator(controller: _terminal),
                    ),
                  ),
                ],
              ),
              body: SafeArea(
                top: false,
                child: Row(
                  children: [
                    if (wide) ...[
                      NavigationRail(
                        selectedIndex: _section,
                        onDestinationSelected: _selectSection,
                        labelType: NavigationRailLabelType.all,
                        destinations: _railDestinations(),
                      ),
                      const VerticalDivider(width: 1),
                    ],
                    Expanded(
                      child: Column(
                        children: [
                          if (_workspace.error case final message?)
                            _ErrorBanner(
                              message: message,
                              onDismiss: _workspace.clearError,
                            ),
                          Expanded(child: content),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              bottomNavigationBar: wide
                  ? null
                  : NavigationBar(
                      selectedIndex: _section,
                      onDestinationSelected: _selectSection,
                      destinations: _navigationDestinations(),
                    ),
            );
          },
        );
      },
    );
  }

  List<NavigationRailDestination> _railDestinations() => const [
    NavigationRailDestination(
      icon: Icon(Icons.terminal),
      label: Text('Terminal'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.folder_outlined),
      selectedIcon: Icon(Icons.folder),
      label: Text('Archivos'),
    ),
    NavigationRailDestination(icon: Icon(Icons.code), label: Text('Editor')),
  ];

  List<NavigationDestination> _navigationDestinations() => const [
    NavigationDestination(icon: Icon(Icons.terminal), label: 'Terminal'),
    NavigationDestination(
      icon: Icon(Icons.folder_outlined),
      selectedIcon: Icon(Icons.folder),
      label: 'Archivos',
    ),
    NavigationDestination(icon: Icon(Icons.code), label: 'Editor'),
  ];

  void _selectSection(int section) {
    FocusScope.of(context).unfocus();
    setState(() => _section = section);
  }

  Future<void> _openEntry(WorkspaceEntry entry) async {
    await _workspace.openEntry(entry);
    if (!entry.isDirectory && _workspace.error == null && mounted) {
      setState(() => _section = 2);
    }
  }

  Future<void> _createEntry({required bool directory}) async {
    final name = await _requestName(
      title: directory ? 'Nueva carpeta' : 'Nuevo archivo',
      hint: directory ? 'nombre-de-carpeta' : 'script.sh',
    );
    if (name == null || name.trim().isEmpty) return;
    final created = directory
        ? await _workspace.createDirectory(name)
        : await _workspace.createFile(name);
    if (created && mounted) {
      setState(() => _section = directory ? 1 : 2);
    }
  }

  Future<String?> _requestName({required String title, required String hint}) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) {
        void submit() => Navigator.of(dialogContext).pop(controller.text);
        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(hintText: hint, labelText: 'Nombre'),
            onSubmitted: (_) => submit(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(onPressed: submit, child: const Text('Crear')),
          ],
        );
      },
    ).whenComplete(controller.dispose);
  }

  Future<void> _saveActive() async {
    if (await _workspace.saveActive() && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Archivo guardado')));
    }
  }

  Future<void> _runActive() async {
    final document = _workspace.activeDocument;
    if (document == null) return;
    final command = runCommandForFile(document.path);
    if (command == null) return;
    if (!await _workspace.saveActive() || !mounted) return;
    try {
      _terminal.runCommand(command);
      setState(() => _section = 0);
    } on Object catch (exception) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(exception.toString())));
    }
  }
}

final class _SessionIndicator extends StatelessWidget {
  const _SessionIndicator({required this.controller});

  final TerminalController controller;

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (controller.status) {
      TerminalStatus.starting => (UqoderColors.muted, 'Iniciando'),
      TerminalStatus.ready => (UqoderColors.accent, 'En ejecución'),
      TerminalStatus.exited => (UqoderColors.muted, 'Terminado'),
      TerminalStatus.error => (UqoderColors.danger, 'Error'),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

final class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: UqoderColors.danger.withValues(alpha: 0.12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: UqoderColors.danger),
            const SizedBox(width: 10),
            Expanded(child: Text(message, maxLines: 3)),
            IconButton(
              tooltip: 'Cerrar',
              onPressed: onDismiss,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}
