import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uqoder/application/workbench_controller.dart';
import 'package:uqoder/domain/entities/status_model.dart';
import 'package:uqoder/presentation/components/activity_bar.dart';
import 'package:uqoder/presentation/components/panel_divider.dart';
import 'package:uqoder/presentation/components/status_bar.dart';
import 'package:uqoder/presentation/components/workbench_shell.dart';
import 'package:uqoder/presentation/design_system/uqoder_tokens.dart';

/// Prueba de los separadores de paneles en verde acento (v0.1.1): el widget
/// [PanelDivider] usa exactamente `UqoderColors.panelDivider` y el layout
/// ancho del workbench lo incluye entre activity bar, lateral y contenido.
void main() {
  testWidgets('PanelDivider pinta con el verde acento atenuado', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [PanelDivider(), PanelDivider(vertical: false)],
          ),
        ),
      ),
    );

    final vertical = tester.widget<Container>(
      find.descendant(of: find.byType(PanelDivider).first, matching: find.byType(Container)),
    );
    expect(vertical.color, UqoderColors.panelDivider);

    final dividers = find.byType(PanelDivider);
    expect(dividers, findsNWidgets(2));
  });

  testWidgets('el layout ancho incluye separadores entre activity bar, lateral y contenido', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: SizedBox(
            width: 1200,
            height: 800,
            child: WorkbenchShell(
              activityItems: const [
                ActivityItem(id: 'files', icon: Icons.folder_outlined, label: 'Archivos'),
              ],
              activeSection: WorkbenchSection.files,
              onSectionSelected: (_, {activityBarLayout = true}) {},
              sidebarWidth: 260,
              sidebarCollapsed: false,
              onSidebarResize: (_) {},
              onToggleSidebar: () {},
              sidebarChild: const SizedBox.shrink(),
              breadcrumbsPath: 'ws',
              onBreadcrumbTap: (_) {},
              headerActions: const [],
              onOpenPalette: () {},
              tabsChild: const SizedBox.shrink(),
              editorChild: const SizedBox.shrink(),
              extraKeysRow: null,
              bottomVisible: true,
              bottomTabs: const ['TERMINAL'],
              bottomActiveIndex: 0,
              bottomHeight: 200,
              bottomChildren: const [SizedBox.shrink()],
              onBottomTabSelected: (_) {},
              onBottomResize: (_) {},
              onBottomClose: () {},
              statusChild: const StatusBar(model: StatusModel(language: 'Dart')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Dos separadores verticales en el layout ancho (activity|lateral y
    // lateral|contenido) y uno horizontal encima de la barra de estado.
    expect(find.byType(PanelDivider), findsNWidgets(3));
    await tester.binding.setSurfaceSize(null);
  });
}
