import 'package:material_ui/material_ui.dart';

import '../design_system/uqoder_tokens.dart';

/// Panel inferior con pestañas (TERMINAL / PROBLEMAS / SALIDA) y un splitter
/// superior para redimensionarlo arrastrando.
///
/// Es puro: recibe las pestañas, el índice activo, la altura y los callbacks.
/// El contenido de cada pestaña llega como [children].
class BottomPanel extends StatelessWidget {
  const BottomPanel({
    required this.tabs,
    required this.activeIndex,
    required this.height,
    required this.children,
    required this.onTabSelected,
    required this.onResize,
    required this.onClose,
    super.key,
  });

  /// Etiquetas visibles de las pestañas.
  final List<String> tabs;

  /// Índice de la pestaña activa.
  final int activeIndex;

  /// Altura actual del panel; el splitter la usa como punto de partida del
  /// arrastre (el tamaño real lo impone el padre con un `SizedBox`).
  final double height;

  /// Contenido de cada pestaña, en el mismo orden que [tabs].
  final List<Widget> children;

  final ValueChanged<int> onTabSelected;
  final ValueChanged<double> onResize;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _Splitter(height: height, onResize: onResize),
        Container(
          height: 32,
          color: UqoderColors.bg1,
          padding: const EdgeInsets.symmetric(horizontal: UqoderSpace.x2),
          child: Row(
            children: [
              for (var index = 0; index < tabs.length; index++) ...[
                _PanelTab(
                  label: tabs[index],
                  active: index == activeIndex,
                  onTap: () => onTabSelected(index),
                ),
                if (index < tabs.length - 1)
                  const SizedBox(width: UqoderSpace.x1),
              ],
              const Spacer(),
              IconButton(
                tooltip: 'Cerrar panel',
                onPressed: onClose,
                icon: const Icon(Icons.close),
                iconSize: 14,
                visualDensity: VisualDensity.compact,
                color: UqoderColors.muted,
              ),
            ],
          ),
        ),
        Divider(height: 1, color: UqoderColors.panelDivider),
        Expanded(
          child: IndexedStack(index: activeIndex, children: children),
        ),
      ],
    );
  }
}

final class _PanelTab extends StatelessWidget {
  const _PanelTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(UqoderRadius.control),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: UqoderSpace.x2,
          vertical: UqoderSpace.x1,
        ),
        decoration: BoxDecoration(
          color: active ? UqoderColors.bg2 : UqoderColors.transparent,
          borderRadius: BorderRadius.circular(UqoderRadius.control),
        ),
        child: Text(
          label,
          style: UqoderType.uiSmall.copyWith(
            color: active ? UqoderColors.text : UqoderColors.muted,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

/// Tirador horizontal de 6 px que emite la nueva altura al arrastrar.
final class _Splitter extends StatefulWidget {
  const _Splitter({required this.height, required this.onResize});

  final double height;
  final ValueChanged<double> onResize;

  @override
  State<_Splitter> createState() => _SplitterState();
}

final class _SplitterState extends State<_Splitter> {
  double _dragHeight = 0;

  @override
  void initState() {
    super.initState();
    _dragHeight = widget.height;
  }

  @override
  void didUpdateWidget(covariant _Splitter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.height != widget.height) _dragHeight = widget.height;
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.resizeRow,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onVerticalDragUpdate: (details) {
          _dragHeight -= details.delta.dy;
          widget.onResize(_dragHeight);
        },
        child: Container(
          height: UqoderSizes.splitter,
          color: UqoderColors.panelDivider,
          alignment: Alignment.center,
          child: Container(height: 1, color: UqoderColors.accent),
        ),
      ),
    );
  }
}
