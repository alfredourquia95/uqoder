import 'package:material_ui/material_ui.dart';

import '../workspace/workspace_controller.dart';
import '../workspace/workspace_repository.dart';
import 'uqoder_theme.dart';

final class FilesPanel extends StatelessWidget {
  const FilesPanel({
    required this.controller,
    required this.onOpenEntry,
    required this.onCreateFile,
    required this.onCreateDirectory,
    super.key,
  });

  final WorkspaceController controller;
  final Future<void> Function(WorkspaceEntry entry) onOpenEntry;
  final VoidCallback onCreateFile;
  final VoidCallback onCreateDirectory;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.only(left: 16, right: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    controller.currentRelativePath,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Nuevo archivo',
                  onPressed: onCreateFile,
                  icon: const Icon(Icons.note_add_outlined),
                ),
                IconButton(
                  tooltip: 'Nueva carpeta',
                  onPressed: onCreateDirectory,
                  icon: const Icon(Icons.create_new_folder_outlined),
                ),
                IconButton(
                  tooltip: 'Actualizar',
                  onPressed: controller.refresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        Expanded(child: _buildList()),
      ],
    );
  }

  Widget _buildList() {
    final extra = controller.canGoUp ? 1 : 0;
    if (controller.isBusy && controller.entries.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: controller.entries.length + extra + 1,
        separatorBuilder: (_, _) => const Divider(height: 1, indent: 52),
        itemBuilder: (context, index) {
          if (controller.canGoUp) {
            if (index == 0) {
              return ListTile(
                leading: const Icon(Icons.arrow_upward),
                title: const Text('Carpeta superior'),
                onTap: controller.goUp,
              );
            }
            index--;
          }
          if (index == controller.entries.length) {
            if (controller.entries.isNotEmpty) {
              return const SizedBox(height: 24);
            }
            return const Padding(
              padding: EdgeInsets.all(32),
              child: Center(
                child: Text(
                  'Carpeta vacía. Crea un archivo para empezar.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: UqoderColors.muted),
                ),
              ),
            );
          }
          final entry = controller.entries[index];
          return ListTile(
            key: ValueKey(entry.path),
            leading: Icon(
              entry.isDirectory
                  ? Icons.folder_outlined
                  : Icons.description_outlined,
              color: entry.isDirectory
                  ? UqoderColors.accent
                  : UqoderColors.muted,
            ),
            title: Text(entry.name),
            trailing: entry.isDirectory
                ? const Icon(Icons.chevron_right, size: 18)
                : null,
            onTap: () => onOpenEntry(entry),
          );
        },
      ),
    );
  }
}
