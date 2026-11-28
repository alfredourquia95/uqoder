import 'package:material_ui/material_ui.dart';

import '../design_system/uqoder_tokens.dart';

/// Migas de pan de la ruta activa.
///
/// [path] se recibe ya relativo al workspace, por ejemplo `uqoder/lib/main.dart`.
/// Al tocar el segmento `i` se emite `onSegmentTap(i)`; el workbench reconstruye
/// la ruta acumulada.
class Breadcrumbs extends StatelessWidget {
  const Breadcrumbs({required this.path, required this.onSegmentTap, super.key});

  final String path;
  final ValueChanged<int> onSegmentTap;

  @override
  Widget build(BuildContext context) {
    final segments = path.split('/').where((segment) => segment.isNotEmpty).toList();
    return Container(
      height: UqoderSizes.breadcrumbs,
      color: UqoderColors.bg2,
      padding: const EdgeInsets.symmetric(horizontal: UqoderSpace.x3),
      child: Row(
        children: [
          for (var index = 0; index < segments.length; index++) ...[
            if (index > 0)
              Icon(
                Icons.chevron_right,
                size: 14,
                color: UqoderColors.muted,
              ),
            InkWell(
              onTap: () => onSegmentTap(index),
              borderRadius: BorderRadius.circular(UqoderRadius.control),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: UqoderSpace.x1,
                  vertical: 2,
                ),
                child: Text(
                  segments[index],
                  style: UqoderType.codeSmall.copyWith(
                    color: index == segments.length - 1
                        ? UqoderColors.text
                        : UqoderColors.muted,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
