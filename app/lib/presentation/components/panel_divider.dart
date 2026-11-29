import 'package:material_ui/material_ui.dart';

import '../design_system/uqoder_tokens.dart';

/// Separador de 1 px entre paneles del workbench, en verde acento atenuado.
///
/// Sustituye a los bordes grises (`UqoderColors.border`) en los límites
/// activity bar / lateral / panel inferior / barra de estado (v0.1.1).
class PanelDivider extends StatelessWidget {
  const PanelDivider({super.key, this.vertical = true});

  /// Si es true el separador es vertical (entre columnas); si no, horizontal.
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: vertical ? 1 : null,
      height: vertical ? null : 1,
      color: UqoderColors.panelDivider,
    );
  }
}
