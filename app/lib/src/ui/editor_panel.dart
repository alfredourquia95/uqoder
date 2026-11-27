import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../terminal/shell_command.dart';
import '../workspace/workspace_controller.dart';
import 'uqoder_theme.dart';

final class EditorPanel extends StatelessWidget {
  const EditorPanel({
    required this.controller,
    required this.onSave,
    required this.onRun,
    required this.onCreateFile,
    super.key,
  });

  final WorkspaceController controller;
  final Future<void> Function() onSave;
  final Future<void> Function() onRun;
  final VoidCallback onCreateFile;

  @override
  Widget build(BuildContext context) {
    final document = controller.activeDocument;
    if (document == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.code, size: 42, color: UqoderColors.muted),
              const SizedBox(height: 16),
              const Text('Abre un archivo desde el explorador.'),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onCreateFile,
                icon: const Icon(Icons.add),
                label: const Text('Nuevo archivo'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            itemCount: controller.documents.length,
            separatorBuilder: (_, _) => const SizedBox(width: 4),
            itemBuilder: (context, index) {
              final item = controller.documents[index];
              return _DocumentTab(
                document: item,
                selected: item.path == document.path,
                onSelect: () => controller.selectDocument(item.path),
                onClose: () => _closeDocument(context, item),
              );
            },
          ),
        ),
        const Divider(height: 1),
        SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    document.path,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: UqoderColors.muted,
                      fontFamily: 'monospace',
                      fontSize: 11,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Guardar',
                  onPressed: () => unawaited(onSave()),
                  icon: const Icon(Icons.save_outlined),
                ),
                if (runCommandForFile(document.path) != null)
                  FilledButton.icon(
                    onPressed: () => unawaited(onRun()),
                    icon: const Icon(Icons.play_arrow, size: 18),
                    label: const Text('Ejecutar'),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: UqoderColors.background,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextField(
                controller: document.controller,
                expands: true,
                maxLines: null,
                textAlignVertical: TextAlignVertical.top,
                keyboardType: TextInputType.multiline,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 14,
                  height: 1.5,
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  hintText: 'Escribe código…',
                ),
              ),
            ),
          ),
        ),
        Container(
          width: double.infinity,
          color: UqoderColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          child: Text(
            '${document.lineCount} líneas · '
            '${document.isDirty ? 'sin guardar' : 'guardado'}',
            style: const TextStyle(color: UqoderColors.muted, fontSize: 11),
          ),
        ),
      ],
    );
  }

  Future<void> _closeDocument(
    BuildContext context,
    OpenDocument document,
  ) async {
    var close = true;
    if (document.isDirty) {
      close =
          await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('Cerrar sin guardar'),
              content: Text(
                '${document.name} tiene cambios sin guardar. Se perderán al cerrarlo.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('Descartar'),
                ),
              ],
            ),
          ) ??
          false;
    }
    if (close) controller.closeDocument(document.path);
  }
}

final class _DocumentTab extends StatelessWidget {
  const _DocumentTab({
    required this.document,
    required this.selected,
    required this.onSelect,
    required this.onClose,
  });

  final OpenDocument document;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? UqoderColors.raised : Colors.transparent,
      borderRadius: BorderRadius.circular(7),
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(7),
        child: Padding(
          padding: const EdgeInsets.only(left: 12, right: 3),
          child: Row(
            children: [
              if (document.isDirty) ...[
                const Icon(Icons.circle, size: 7, color: UqoderColors.accent),
                const SizedBox(width: 6),
              ],
              Text(document.name, style: const TextStyle(fontSize: 12)),
              IconButton(
                tooltip: 'Cerrar ${document.name}',
                onPressed: onClose,
                icon: const Icon(Icons.close, size: 16),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
