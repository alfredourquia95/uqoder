import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uqoder/presentation/components/mac_terminal_chrome.dart';
import 'package:uqoder/presentation/design_system/uqoder_tokens.dart';

/// Pruebas de la barra estilo macOS del terminal (v0.1.1): semáforo con los
/// tres colores del sistema de diseño, título con la pestaña activa y
/// callbacks de cerrar/minimizar/maximizar.
void main() {
  testWidgets('muestra semáforo macOS, título con pestaña y emite callbacks', (tester) async {
    var closes = 0;
    var minimizes = 0;
    var maximizes = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MacTerminalChrome(
            title: 'Terminal',
            activeTab: 'TERMINAL',
            onClose: () => closes++,
            onMinimize: () => minimizes++,
            onMaximize: () => maximizes++,
          ),
        ),
      ),
    );

    // Semáforo con los tres colores macOS.
    final circles = tester.widgetList<Container>(
      find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).shape == BoxShape.circle,
      ),
    );
    final colors = circles
        .map((c) => (c.decoration as BoxDecoration).color)
        .toSet();
    expect(colors, containsAll(<Color>{
      UqoderColors.macClose,
      UqoderColors.macMinimize,
      UqoderColors.macMaximize,
    }));

    // Título con la pestaña activa.
    expect(find.text('Terminal — TERMINAL'), findsOneWidget);

    // Cada botón del semáforo emite su callback.
    await tester.tap(find.byTooltip('Cerrar terminal'));
    await tester.tap(find.byTooltip('Ocultar panel'));
    await tester.tap(find.byTooltip('Maximizar panel'));
    await tester.pump();
    expect(closes, 1);
    expect(minimizes, 1);
    expect(maximizes, 1);
  });
}
