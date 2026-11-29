import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uqoder/application/workbench_controller.dart';
import 'package:uqoder/domain/entities/document.dart';
import 'package:uqoder/domain/entities/file_node.dart';
import 'package:uqoder/domain/entities/status_model.dart';
import 'package:uqoder/presentation/components/activity_bar.dart';
import 'package:uqoder/presentation/components/editor_tabs.dart';
import 'package:uqoder/presentation/components/file_tree.dart';
import 'package:uqoder/presentation/components/status_bar.dart';
import 'package:uqoder/presentation/components/workbench_shell.dart';
import 'package:uqoder/presentation/design_system/uqoder_theme.dart';
import 'package:uqoder/presentation/design_system/uqoder_tokens.dart';

/// Golden test del [WorkbenchShell] a 1200 dp: layout completo con barra de
/// actividades, lateral, cabecera con botón central, pestañas, editor, panel
/// inferior y barra de estado.
///
/// Para regenerar la imagen: `flutter test --update-goldens`.
void main() {
  testWidgets('WorkbenchShell a 1200 dp', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    await tester.pumpWidget(
      MaterialApp(
        theme: UqoderTheme.dark,
        home: Scaffold(
          body: WorkbenchShell(
            activityItems: const [
              ActivityItem(id: 'files', icon: Icons.folder_outlined, label: 'Archivos'),
              ActivityItem(id: 'editor', icon: Icons.code, label: 'Editor'),
              ActivityItem(id: 'terminal', icon: Icons.terminal, label: 'Terminal'),
            ],
            activeSection: WorkbenchSection.editor,
            onSectionSelected: (_, {activityBarLayout = true}) {},
            sidebarWidth: 260,
            sidebarCollapsed: false,
            onSidebarResize: (_) {},
            onToggleSidebar: () {},
            sidebarChild: const FileTree(
              nodes: [
                FileNode(path: '/ws', name: 'ws', isDirectory: true, isExpanded: true),
                FileNode(path: '/ws/main.dart', name: 'main.dart', isDirectory: false, depth: 1),
                FileNode(path: '/ws/lib', name: 'lib', isDirectory: true, depth: 1),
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
              tabs: [
                Document(path: '/ws/main.dart', text: 'void main() {}\n', savedText: 'void main() {}\n'),
                Document(path: '/ws/lib/util.dart', text: '// editado'),
              ],
              activeIndex: 0,
              onSelect: (_) {},
              onClose: (_) {},
            ),
            editorChild: const ColoredBox(
              color: UqoderColors.bg2,
              child: Center(child: Text('void main() {}')),
            ),
            extraKeysRow: null,
            bottomVisible: true,
            bottomTabs: const ['TERMINAL', 'PROBLEMAS', 'SALIDA'],
            bottomActiveIndex: 0,
            bottomHeight: 260,
            bottomChildren: const [
              ColoredBox(color: UqoderColors.bg2, child: Center(child: Text(r'~ $'))),
              ColoredBox(color: UqoderColors.bg2, child: Center(child: Text('Sin problemas'))),
              ColoredBox(color: UqoderColors.bg2, child: Center(child: Text('salida'))),
            ],
            onBottomTabSelected: (_) {},
            onBottomResize: (_) {},
            onBottomClose: () {},
            statusChild: const StatusBar(
              model: StatusModel(line: 1, column: 1, language: 'Dart'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(WorkbenchShell),
      matchesGoldenFile('goldens/workbench_shell_1200.png'),
    );
    await tester.binding.setSurfaceSize(null);
  });
}

void _noop() {}
void _noopNode(FileNode node) {}
