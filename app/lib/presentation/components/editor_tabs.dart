import 'package:material_ui/material_ui.dart';

import '../../domain/entities/document.dart';
import '../design_system/uqoder_tokens.dart';

/// Pestañas de documentos abiertos.
///
/// El punto indica cambios sin guardar y la pestaña activa tiene un borde
/// inferior con el color de acento. No decide nada: solo emite índices.
class EditorTabs extends StatelessWidget {
  const EditorTabs({
    required this.tabs,
    required this.activeIndex,
    required this.onSelect,
    required this.onClose,
    super.key,
  });

  final List<Document> tabs;
  final int activeIndex;
  final ValueChanged<int> onSelect;
  final ValueChanged<int> onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: UqoderSizes.tabs,
      color: UqoderColors.bg1,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: tabs.length,
        itemBuilder: (context, index) {
          final tab = tabs[index];
          final active = index == activeIndex;
          return _Tab(
            document: tab,
            active: active,
            onSelect: () => onSelect(index),
            onClose: () => onClose(index),
          );
        },
      ),
    );
  }
}

final class _Tab extends StatelessWidget {
  const _Tab({
    required this.document,
    required this.active,
    required this.onSelect,
    required this.onClose,
  });

  final Document document;
  final bool active;
  final VoidCallback onSelect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: active ? UqoderColors.bg2 : UqoderColors.bg1,
        border: Border(
          bottom: BorderSide(
            color: active ? UqoderColors.accent : UqoderColors.transparent,
            width: 2,
          ),
        ),
      ),
      child: InkWell(
        onTap: onSelect,
        child: Padding(
          padding: const EdgeInsets.only(
            left: UqoderSpace.x3,
            right: UqoderSpace.x1,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (document.isDirty) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: UqoderColors.accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: UqoderSpace.x2),
              ],
              Text(
                document.name,
                style: UqoderType.uiSmall.copyWith(
                  color: active ? UqoderColors.text : UqoderColors.muted,
                ),
              ),
              IconButton(
                tooltip: 'Cerrar ${document.name}',
                onPressed: onClose,
                icon: const Icon(Icons.close),
                iconSize: 14,
                visualDensity: VisualDensity.compact,
                color: UqoderColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
