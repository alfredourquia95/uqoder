import 'package:material_ui/material_ui.dart';

import '../../domain/entities/file_node.dart';
import '../design_system/uqoder_tokens.dart';

/// Árbol de archivos del workspace con guías de indentación.
///
/// Recibe la lista plana [nodes] ya aplanada con [FileNode.depth]; al tocar una
/// carpeta se invoca [onOpen] y el controlador decide si despliega o navega.
class FileTree extends StatelessWidget {
  const FileTree({
    required this.nodes,
    required this.onOpen,
    required this.onCreateFile,
    required this.onCreateDir,
    super.key,
  });

  final List<FileNode> nodes;
  final ValueChanged<FileNode> onOpen;
  final VoidCallback onCreateFile;
  final VoidCallback onCreateDir;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: UqoderSizes.header,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: UqoderSpace.x3),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'EXPLORADOR',
                    style: UqoderType.uiSmall.copyWith(
                      color: UqoderColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Nuevo archivo',
                  onPressed: onCreateFile,
                  icon: const Icon(Icons.note_add_outlined),
                  iconSize: 16,
                  visualDensity: VisualDensity.compact,
                  color: UqoderColors.muted,
                ),
                IconButton(
                  tooltip: 'Nueva carpeta',
                  onPressed: onCreateDir,
                  icon: const Icon(Icons.create_new_folder_outlined),
                  iconSize: 16,
                  visualDensity: VisualDensity.compact,
                  color: UqoderColors.muted,
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: nodes.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(UqoderSpace.x4),
                    child: Text(
                      'Carpeta vacía. Crea un archivo para empezar.',
                      textAlign: TextAlign.center,
                      style: UqoderType.uiSmall.copyWith(
                        color: UqoderColors.muted,
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: nodes.length,
                  itemBuilder: (context, index) {
                    final node = nodes[index];
                    return _TreeTile(node: node, onTap: () => onOpen(node));
                  },
                ),
        ),
      ],
    );
  }
}

final class _TreeTile extends StatelessWidget {
  const _TreeTile({required this.node, required this.onTap});

  final FileNode node;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = node.isDirectory
        ? (node.isExpanded ? Icons.folder_open : Icons.folder_outlined)
        : Icons.description_outlined;
    final color = node.isDirectory ? UqoderColors.accent : UqoderColors.muted;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 28,
        child: Row(
          children: [
            _IndentGuides(depth: node.depth),
            Icon(icon, size: 16, color: color),
            const SizedBox(width: UqoderSpace.x2),
            Expanded(
              child: Text(
                node.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: UqoderType.ui.copyWith(color: UqoderColors.text),
              ),
            ),
            if (node.isDirectory)
              Icon(
                node.isExpanded
                    ? Icons.keyboard_arrow_down
                    : Icons.chevron_right,
                size: 16,
                color: UqoderColors.muted,
              ),
            const SizedBox(width: UqoderSpace.x2),
          ],
        ),
      ),
    );
  }
}

/// Dibuja una guía vertical por cada nivel de anidamiento del nodo.
final class _IndentGuides extends StatelessWidget {
  const _IndentGuides({required this.depth});

  final int depth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: depth * 14.0,
      height: 28,
      child: CustomPaint(painter: _IndentGuidesPainter(depth)),
    );
  }
}

final class _IndentGuidesPainter extends CustomPainter {
  _IndentGuidesPainter(this.depth);

  final int depth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = UqoderColors.border
      ..strokeWidth = 1;
    for (var level = 0; level < depth; level++) {
      final x = level * 14.0 + 7.0;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _IndentGuidesPainter oldDelegate) =>
      oldDelegate.depth != depth;
}
