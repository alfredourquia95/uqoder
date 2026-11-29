import 'package:material_ui/material_ui.dart';

import '../design_system/uqoder_tokens.dart';

/// Barra superior estilo macOS para el panel del terminal (v0.1.1).
///
/// Widget puro: recibe el título, los callbacks de cerrar/minimizar/maximizar
/// y la pestaña activa. El semáforo usa los colores de `UqoderColors`
/// (`macClose`, `macMinimize`, `macMaximize`); el alto es
/// [UqoderSizes.terminalChrome].
class MacTerminalChrome extends StatelessWidget {
  const MacTerminalChrome({
    required this.title,
    this.activeTab,
    this.onClose,
    this.onMinimize,
    this.onMaximize,
    super.key,
  });

  /// Título centrado (p. ej. «Terminal — /ws»).
  final String title;

  /// Pestaña activa del panel inferior, para mostrarla junto al título.
  final String? activeTab;

  /// Cierra el panel inferior (botón rojo).
  final VoidCallback? onClose;

  /// Minimiza/oculta el panel (botón amarillo).
  final VoidCallback? onMinimize;

  /// Maximiza/restaura la altura del panel (botón verde).
  final VoidCallback? onMaximize;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: UqoderSizes.terminalChrome,
      color: UqoderColors.bg1,
      padding: const EdgeInsets.symmetric(horizontal: UqoderSpace.x3),
      child: Row(
        children: [
          // Semáforo macOS: cerrar, minimizar, maximizar.
          _TrafficLight(color: UqoderColors.macClose, onTap: onClose, tooltip: 'Cerrar terminal'),
          const SizedBox(width: UqoderSpace.x2),
          _TrafficLight(color: UqoderColors.macMinimize, onTap: onMinimize, tooltip: 'Ocultar panel'),
          const SizedBox(width: UqoderSpace.x2),
          _TrafficLight(color: UqoderColors.macMaximize, onTap: onMaximize, tooltip: 'Maximizar panel'),
          const SizedBox(width: UqoderSpace.x3),
          Expanded(
            child: Text(
              activeTab == null ? title : '$title — $activeTab',
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: UqoderType.uiSmall.copyWith(color: UqoderColors.muted),
            ),
          ),
          // Placeholder simétrico para que el título quede centrado.
          const SizedBox(width: UqoderSpace.x6 * 3),
        ],
      ),
    );
  }
}

final class _TrafficLight extends StatelessWidget {
  const _TrafficLight({
    required this.color,
    required this.onTap,
    required this.tooltip,
  });

  final Color color;
  final VoidCallback? onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(UqoderRadius.pill),
        child: Container(
          width: UqoderSizes.trafficLight,
          height: UqoderSizes.trafficLight,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
