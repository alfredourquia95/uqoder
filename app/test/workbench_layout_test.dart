import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uqoder/application/workbench_controller.dart';
import 'package:uqoder/domain/entities/document.dart';
import 'package:uqoder/domain/entities/file_node.dart';
import 'package:uqoder/domain/entities/status_model.dart';
import 'package:uqoder/presentation/components/activity_bar.dart';
import 'package:uqoder/presentation/components/editor_tabs.dart';
import 'package:uqoder/presentation/components/file_tree.dart';
import 'package:uqoder/presentation/components/side_bar.dart';
import 'package:uqoder/presentation/components/status_bar.dart';
import 'package:uqoder/presentation/components/workbench_shell.dart';
import 'package:uqoder/presentation/design_system/uqoder_tokens.dart';

/// Pruebas de layout responsive del [WorkbenchShell] en los tres rangos:
/// 1200 dp (completo), 840/700 dp (lateral en overlay) y <600 dp (navegación
/// inferior con un panel a la vez).
void main() {
  Widget buildShell(double width, {bool collapsed = false}) {
    return MaterialApp(
      theme: ThemeData.dark(),
      home: Scaffold(
        body: SizedBox(
          width: width,
          height: 800,
          child: WorkbenchShell(
            activityItems: const [
              ActivityItem(id: 'files', icon: Icons.folder_outlined, label: 'Archivos'),
              ActivityItem(id: 'editor', icon: Icons.code, label: 'Editor'),
              ActivityItem(id: 'terminal', icon: Icons.terminal, label: 'Terminal'),
            ],
            activeSection: WorkbenchSection.editor,
            onSectionSelected: (_, {activityBarLayout = true}) {},
            sidebarWidth: 260,
            sidebarCollapsed: collapsed,
            onSidebarResize: (_) {},
            onToggleSidebar: () {},
            sidebarChild: const FileTree(
              nodes: [
                FileNode(path: '/ws', name: 'ws', isDirectory: true),
                FileNode(path: '/ws/main.dart', name: 'main.dart', isDirectory: false, depth: 1),
              ],
              onOpen: _noopNode,
              onCreateFile: _noop,
              onCreateDir: _noop,
            ),
            breadcrumbsPath: 'ws/main.dart',
            onBreadcrumbTap: (_) {},
            headerActions: const [],
            onOpenPalette: () {},
            tabsChild: EditorTabs(
              tabs: [Document(path: '/ws/main.dart', text: 'void main() {}')],
              activeIndex: 0,
              onSelect: (_) {},
              onClose: (_) {},
            ),
            editorChild: const ColoredBox(
              color: UqoderColors.bg2,
              child: Center(child: Text('editor')),
            ),
            extraKeysRow: null,
            bottomVisible: true,
            bottomTabs: const ['TERMINAL', 'PROBLEMAS', 'SALIDA'],
            bottomActiveIndex: 0,
            bottomHeight: 260,
            bottomChildren: const [
              ColoredBox(color: UqoderColors.bg2, child: Center(child: Text('terminal'))),
              ColoredBox(color: UqoderColors.bg2, child: Center(child: Text('problemas'))),
              ColoredBox(color: UqoderColors.bg2, child: Center(child: Text('salida'))),
            ],
            onBottomTabSelected: (_) {},
            onBottomResize: (_) {},
            onBottomClose: () {},
            statusChild: const StatusBar(model: StatusModel(language: 'Dart')),
          ),
        ),
      ),
    );
  }

  testWidgets('a 1200 dp hay layout completo sin navegación inferior', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    await tester.pumpWidget(buildShell(1200));
    await tester.pumpAndSettle();

    expect(find.byType(ActivityBar), findsOneWidget);
    expect(find.byType(SideBar), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(FileTree), findsOneWidget);
    expect(find.byType(EditorTabs), findsOneWidget);
    expect(find.byType(StatusBar), findsOneWidget);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('a 840 dp sigue el layout completo (límite inferior del rango ancho)', (tester) async {
    await tester.binding.setSurfaceSize(const Size(840, 800));
    await tester.pumpWidget(buildShell(840));
    await tester.pumpAndSettle();

    expect(find.byType(ActivityBar), findsOneWidget);
    expect(find.byType(SideBar), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('entre 600 y 840 dp la barra lateral es overlay y se puede cerrar', (tester) async {
    await tester.binding.setSurfaceSize(const Size(700, 800));
    await tester.pumpWidget(buildShell(700));
    await tester.pumpAndSettle();

    // Hay barra de actividades y la barra lateral flota (overlay visible).
    expect(find.byType(ActivityBar), findsOneWidget);
    expect(find.byType(SideBar), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    // Al colapsarla desaparece del overlay.
    await tester.pumpWidget(buildShell(700, collapsed: true));
    await tester.pumpAndSettle();
    expect(find.byType(SideBar), findsNothing);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('a 600 dp todavía es layout medio (límite inferior del overlay)', (tester) async {
    await tester.binding.setSurfaceSize(const Size(600, 800));
    await tester.pumpWidget(buildShell(600));
    await tester.pumpAndSettle();

    expect(find.byType(ActivityBar), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('por debajo de 600 dp hay navegación inferior y un panel a la vez', (tester) async {
    await tester.binding.setSurfaceSize(const Size(599, 800));
    await tester.pumpWidget(buildShell(599));
    await tester.pumpAndSettle();

    // Sin barra de actividades ni barra lateral fija: solo navegación inferior.
    expect(find.byType(ActivityBar), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    // En la sección editor se ve el editor, no el árbol de archivos.
    expect(find.text('editor'), findsOneWidget);
    expect(find.byType(FileTree), findsNothing);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('la fila de teclas extra solo aparece en layout estrecho (sección terminal)', (tester) async {
    final keysRow = Container(
      key: const Key('extra-keys'),
      color: UqoderColors.bg1,
      child: const Center(child: Text('teclas')),
    );

    Widget buildWithKeys(double width, WorkbenchSection section) {
      return MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: SizedBox(
            width: width,
            height: 800,
            child: WorkbenchShell(
              activityItems: const [
                ActivityItem(id: 'files', icon: Icons.folder_outlined, label: 'Archivos'),
                ActivityItem(id: 'editor', icon: Icons.code, label: 'Editor'),
                ActivityItem(id: 'terminal', icon: Icons.terminal, label: 'Terminal'),
              ],
              activeSection: section,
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
              editorChild: const ColoredBox(
                color: UqoderColors.bg2,
                child: Center(child: Text('editor')),
              ),
              extraKeysRow: keysRow,
              bottomVisible: true,
              bottomTabs: const ['TERMINAL'],
              bottomActiveIndex: 0,
              bottomHeight: 260,
              bottomChildren: const [
                ColoredBox(color: UqoderColors.bg2, child: Center(child: Text('terminal'))),
              ],
              onBottomTabSelected: (_) {},
              onBottomResize: (_) {},
              onBottomClose: () {},
              statusChild: const StatusBar(model: StatusModel(language: 'Dart')),
            ),
          ),
        ),
      );
    }

    // Layout ancho con la sección terminal activa: la fila NO está.
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    await tester.pumpWidget(buildWithKeys(1200, WorkbenchSection.terminal));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('extra-keys')), findsNothing);

    // Layout estrecho con la sección terminal activa: la fila SÍ está.
    await tester.binding.setSurfaceSize(const Size(599, 800));
    await tester.pumpWidget(buildWithKeys(599, WorkbenchSection.terminal));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('extra-keys')), findsOneWidget);

    await tester.binding.setSurfaceSize(null);
  });
}

void _noop() {}
void _noopNode(FileNode node) {}
