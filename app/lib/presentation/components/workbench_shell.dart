import 'package:material_ui/material_ui.dart';

import '../../application/workbench_controller.dart' show WorkbenchSection;
import '../design_system/uqoder_tokens.dart';
import 'activity_bar.dart';
import 'bottom_panel.dart';
import 'breadcrumbs.dart';
import 'panel_divider.dart';
import 'side_bar.dart';

/// Ensambla todas las piezas del workbench y decide el layout según el ancho.
///
/// Es un widget puro: recibe modelos y widgets hijos más callbacks, y no
/// contiene lógica de negocio. Tres modos:
///
/// - `>= 840 dp`: layout completo (barra de actividades + lateral + columna
///   principal con editor y panel inferior).
/// - `600–840 dp`: la barra lateral se convierte en overlay sobre el contenido
///   con un scrim que la cierra al tocar fuera.
/// - `< 600 dp`: navegación inferior y un único panel visible a la vez
///   (archivos, editor o terminal).
class WorkbenchShell extends StatelessWidget {
  const WorkbenchShell({
    required this.activityItems,
    required this.activeSection,
    required this.onSectionSelected,
    required this.sidebarWidth,
    required this.sidebarCollapsed,
    required this.onSidebarResize,
    required this.onToggleSidebar,
    required this.sidebarChild,
    required this.breadcrumbsPath,
    required this.onBreadcrumbTap,
    required this.headerActions,
    required this.onOpenPalette,
    required this.tabsChild,
    required this.editorChild,
    required this.extraKeysRow,
    required this.bottomVisible,
    required this.bottomTabs,
    required this.bottomActiveIndex,
    required this.bottomHeight,
    required this.bottomChildren,
    required this.onBottomTabSelected,
    required this.onBottomResize,
    required this.onBottomClose,
    required this.statusChild,
    super.key,
  });

  final List<ActivityItem> activityItems;
  final WorkbenchSection activeSection;

  /// Recibe la sección y si el layout actual tiene barra de actividades
  /// (ancho o medio), donde los botones actúan como toggles de panel.
  final void Function(WorkbenchSection section, {bool activityBarLayout})
  onSectionSelected;

  final double sidebarWidth;
  final bool sidebarCollapsed;
  final ValueChanged<double> onSidebarResize;
  final VoidCallback onToggleSidebar;
  final Widget sidebarChild;

  final String breadcrumbsPath;
  final ValueChanged<int> onBreadcrumbTap;
  final List<Widget> headerActions;
  final VoidCallback onOpenPalette;

  final Widget tabsChild;
  final Widget editorChild;

  /// Fila de teclas extra. Solo se muestra en layout estrecho (navegación
  /// inferior): en ancho/medio el teclado físico ya aporta esas teclas y la
  /// fila robaría espacio vertical.
  final Widget? extraKeysRow;

  final bool bottomVisible;
  final List<String> bottomTabs;
  final int bottomActiveIndex;
  final double bottomHeight;
  final List<Widget> bottomChildren;
  final ValueChanged<int> onBottomTabSelected;
  final ValueChanged<double> onBottomResize;
  final VoidCallback onBottomClose;

  final Widget statusChild;

  /// Columna principal: cabecera, pestañas, editor, panel inferior y estado.
  Widget _mainColumn({required bool withSidebarSpace}) {
    return Column(
      children: [
        _header(),
        tabsChild,
        Expanded(child: editorChild),
        if (bottomVisible)
          SizedBox(height: bottomHeight, child: _bottomPanel()),
        statusChild,
      ],
    );
  }

  Widget _bottomPanel() {
    return BottomPanel(
      tabs: bottomTabs,
      activeIndex: bottomActiveIndex,
      height: bottomHeight,
      onTabSelected: onBottomTabSelected,
      onResize: onBottomResize,
      onClose: onBottomClose,
      children: bottomChildren,
    );
  }

  /// Cabecera con breadcrumbs a la izquierda, el botón circular central que
  /// abre la paleta de comandos y las acciones a la derecha.
  Widget _header() {
    return Container(
      height: UqoderSizes.header,
      color: UqoderColors.bg1,
      child: Row(
        children: [
          Expanded(
            child: Breadcrumbs(
              path: breadcrumbsPath,
              onSegmentTap: onBreadcrumbTap,
            ),
          ),
          Tooltip(
            message: 'Paleta de comandos (Ctrl+P)',
            child: InkWell(
              onTap: onOpenPalette,
              borderRadius: BorderRadius.circular(UqoderRadius.pill),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: UqoderColors.accent),
                ),
                child: const Icon(
                  Icons.bolt_outlined,
                  size: 16,
                  color: UqoderColors.accent,
                ),
              ),
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: headerActions,
            ),
          ),
        ],
      ),
    );
  }

  /// Botón de la barra de actividades según la sección activa.
  String get _activeActivityId => switch (activeSection) {
    WorkbenchSection.files => 'files',
    WorkbenchSection.editor => 'editor',
    WorkbenchSection.terminal => 'terminal',
  };

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width >= UqoderSizes.breakpointWide) return _wideLayout();
        if (width >= UqoderSizes.breakpointCompact) return _mediumLayout();
        return _narrowLayout();
      },
    );
  }

  /// Layout completo: barra de actividades + lateral fija + columna principal.
  Widget _wideLayout() {
    return Row(
      children: [
        ActivityBar(
          items: activityItems,
          activeId: _activeActivityId,
          onSelect: (id) => onSectionSelected(
            _sectionForActivity(id),
            activityBarLayout: true,
          ),
        ),
        const PanelDivider(),
        SideBar(
          width: sidebarWidth,
          collapsed: sidebarCollapsed,
          onResize: onSidebarResize,
          child: sidebarChild,
        ),
        const PanelDivider(),
        Expanded(child: _mainColumn(withSidebarSpace: true)),
      ],
    );
  }

  /// Layout medio: la barra lateral flota sobre el contenido como overlay.
  Widget _mediumLayout() {
    return Stack(
      children: [
        Row(
          children: [
            ActivityBar(
              items: activityItems,
              activeId: _activeActivityId,
              onSelect: (id) => onSectionSelected(
                _sectionForActivity(id),
                activityBarLayout: true,
              ),
            ),
            const PanelDivider(),
            Expanded(child: _mainColumn(withSidebarSpace: false)),
          ],
        ),
        if (!sidebarCollapsed) ...[
          GestureDetector(
            onTap: onToggleSidebar,
            child: Container(color: UqoderColors.scrim),
          ),
          Positioned(
            left: UqoderSizes.activityBar,
            top: 0,
            bottom: 0,
            child: SideBar(
              width: sidebarWidth,
              collapsed: false,
              onResize: onSidebarResize,
              child: sidebarChild,
            ),
          ),
        ],
      ],
    );
  }

  /// Layout estrecho: un panel a la vez con navegación inferior.
  Widget _narrowLayout() {
    return Column(
      children: [
        _header(),
        Expanded(child: _narrowPanel()),
        statusChild,
        NavigationBar(
          height: 64,
          selectedIndex: switch (activeSection) {
            WorkbenchSection.files => 0,
            WorkbenchSection.editor => 1,
            WorkbenchSection.terminal => 2,
          },
          onDestinationSelected: (index) => onSectionSelected(switch (index) {
            0 => WorkbenchSection.files,
            1 => WorkbenchSection.editor,
            _ => WorkbenchSection.terminal,
          }, activityBarLayout: false),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.folder_outlined),
              selectedIcon: Icon(Icons.folder),
              label: 'Archivos',
            ),
            NavigationDestination(
              icon: Icon(Icons.code_outlined),
              selectedIcon: Icon(Icons.code),
              label: 'Editor',
            ),
            NavigationDestination(
              icon: Icon(Icons.terminal_outlined),
              selectedIcon: Icon(Icons.terminal),
              label: 'Terminal',
            ),
          ],
        ),
      ],
    );
  }

  /// Panel visible en modo estrecho según la sección activa.
  Widget _narrowPanel() {
    switch (activeSection) {
      case WorkbenchSection.files:
        return sidebarChild;
      case WorkbenchSection.editor:
        return Column(
          children: [
            tabsChild,
            Expanded(child: editorChild),
          ],
        );
      case WorkbenchSection.terminal:
        return Column(
          children: [
            if (extraKeysRow case final Widget row) row,
            Expanded(child: _bottomPanel()),
          ],
        );
    }
  }

  WorkbenchSection _sectionForActivity(String id) => switch (id) {
    'files' => WorkbenchSection.files,
    'editor' => WorkbenchSection.editor,
    'terminal' => WorkbenchSection.terminal,
    _ => activeSection,
  };
}
