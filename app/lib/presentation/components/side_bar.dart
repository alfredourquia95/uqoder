import 'package:material_ui/material_ui.dart';

import '../design_system/uqoder_tokens.dart';

/// Panel lateral colapsable con un borde derecho que se puede arrastrar.
///
/// El widget no sabe qué contiene: recibe [child]. Cuando [collapsed] es true
/// el ancho animado llega a cero y el tirador desaparece.
class SideBar extends StatelessWidget {
  const SideBar({
    required this.width,
    required this.collapsed,
    required this.onResize,
    required this.child,
    super.key,
  });

  final double width;
  final bool collapsed;
  final ValueChanged<double> onResize;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final target = collapsed ? 0.0 : width;
    return AnimatedContainer(
      duration: UqoderMotion.base,
      curve: UqoderMotion.curve,
      width: target,
      color: UqoderColors.bg1,
      clipBehavior: Clip.hardEdge,
      child: Row(
        children: [
          Expanded(child: child),
          if (!collapsed) _ResizeHandle(width: width, onResize: onResize),
        ],
      ),
    );
  }
}

/// Tirador vertical de 6 px que emite el nuevo ancho al arrastrar.
final class _ResizeHandle extends StatefulWidget {
  const _ResizeHandle({required this.width, required this.onResize});

  final double width;
  final ValueChanged<double> onResize;

  @override
  State<_ResizeHandle> createState() => _ResizeHandleState();
}

final class _ResizeHandleState extends State<_ResizeHandle> {
  double _dragWidth = 0;

  @override
  void initState() {
    super.initState();
    _dragWidth = widget.width;
  }

  @override
  void didUpdateWidget(covariant _ResizeHandle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.width != widget.width) _dragWidth = widget.width;
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragUpdate: (details) {
          _dragWidth += details.delta.dx;
          widget.onResize(_dragWidth);
        },
        child: Container(
          width: UqoderSizes.splitter,
          color: UqoderColors.panelDivider,
          alignment: Alignment.center,
          child: Container(width: 1, color: UqoderColors.accent),
        ),
      ),
    );
  }
}
