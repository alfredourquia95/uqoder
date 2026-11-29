import 'package:material_ui/material_ui.dart';

import '../design_system/uqoder_tokens.dart';

/// Elemento de la barra de actividades.
final class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.icon,
    required this.label,
  });

  /// Identificador estable que el workbench usa para activar la vista.
  final String id;

  /// Icono que se muestra en los 48 px de la barra.
  final IconData icon;

  /// Texto del tooltip; la barra solo muestra iconos.
  final String label;
}

/// Barra lateral de actividades de 48 px.
///
/// Es un widget puro: recibe los items, el activo y un callback. El indicador
/// activo es una línea de 2 px a la izquierda del icono.
class ActivityBar extends StatelessWidget {
  const ActivityBar({
    required this.items,
    required this.activeId,
    required this.onSelect,
    super.key,
  });

  final List<ActivityItem> items;
  final String activeId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: UqoderSizes.activityBar,
      // Separador verde acento entre la barra de actividades y el contenido.
      decoration: BoxDecoration(
        color: UqoderColors.bg0,
        border: Border(
          right: BorderSide(color: UqoderColors.panelDivider, width: 1),
        ),
      ),
      child: Column(
        children: [
          for (final item in items)
            _ActivityButton(
              item: item,
              active: item.id == activeId,
              onTap: () => onSelect(item.id),
            ),
        ],
      ),
    );
  }
}

final class _ActivityButton extends StatelessWidget {
  const _ActivityButton({
    required this.item,
    required this.active,
    required this.onTap,
  });

  final ActivityItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? UqoderColors.accent : UqoderColors.muted;
    return Tooltip(
      message: item.label,
      child: SizedBox(
        height: UqoderSizes.activityBar,
        child: Stack(
          children: [
            if (active)
              Positioned(
                left: 0,
                top: 12,
                bottom: 12,
                child: Container(width: 2, color: UqoderColors.accent),
              ),
            Center(
              child: IconButton(
                onPressed: onTap,
                icon: Icon(item.icon),
                color: color,
                iconSize: 20,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
