import 'package:material_ui/material_ui.dart';

import '../../domain/entities/status_model.dart';
import '../design_system/uqoder_tokens.dart';
import 'panel_divider.dart';

/// Barra de estado inferior de 22 px.
///
/// Muestra, de izquierda a derecha: rama/etiqueta, errores y advertencias,
/// posición del cursor (Ln/Col), codificación y lenguaje. Solo pinta el
/// [StatusModel]; no calcula nada. En su parte superior lleva un separador
/// verde acento (v0.1.1).
class StatusBar extends StatelessWidget {
  const StatusBar({required this.model, super.key});

  final StatusModel model;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const PanelDivider(vertical: false),
        Container(
          height: UqoderSizes.statusBar,
          color: UqoderColors.bg0,
          padding: const EdgeInsets.symmetric(horizontal: UqoderSpace.x2),
          child: Row(
            children: [
              if (model.gitLabel != null) ...[
                const Icon(
                  Icons.account_tree_outlined,
                  size: 12,
                  color: UqoderColors.muted,
                ),
                const SizedBox(width: UqoderSpace.x1),
                Text(
                  model.gitLabel!,
                  style: UqoderType.uiSmall.copyWith(color: UqoderColors.text),
                ),
                const SizedBox(width: UqoderSpace.x3),
              ],
              _StatusItem(
                icon: Icons.error_outline,
                color: UqoderColors.error,
                label: '${model.errors}',
                visible: model.errors > 0,
              ),
              _StatusItem(
                icon: Icons.warning_amber_outlined,
                color: UqoderColors.warn,
                label: '${model.warnings}',
                visible: model.warnings > 0,
              ),
              const Spacer(),
              Text(
                'Ln ${model.line}, Col ${model.column}',
                style: UqoderType.uiSmall.copyWith(color: UqoderColors.muted),
              ),
              const SizedBox(width: UqoderSpace.x3),
              Text(
                model.encoding,
                style: UqoderType.uiSmall.copyWith(color: UqoderColors.muted),
              ),
              const SizedBox(width: UqoderSpace.x3),
              Text(
                model.language,
                style: UqoderType.uiSmall.copyWith(color: UqoderColors.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

final class _StatusItem extends StatelessWidget {
  const _StatusItem({
    required this.icon,
    required this.color,
    required this.label,
    required this.visible,
  });

  final IconData icon;
  final Color color;
  final String label;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    return Row(
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: UqoderSpace.x1),
        Text(label, style: UqoderType.uiSmall.copyWith(color: color)),
        const SizedBox(width: UqoderSpace.x3),
      ],
    );
  }
}
