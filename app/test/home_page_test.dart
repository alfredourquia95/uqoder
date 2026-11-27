import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:uqoder/src/app.dart';
import 'package:uqoder/src/terminal/terminal_session.dart';

final class WidgetTerminalSession implements TerminalSession {
  final controller = StreamController<List<int>>();
  final writes = <List<int>>[];

  @override
  String get description => '/bin/sh (prueba)';
  @override
  Stream<List<int>> get output => controller.stream;
  @override
  bool get isAlive => true;
  @override
  void write(List<int> bytes) => writes.add(List.of(bytes));
  @override
  void resize(int columns, int rows) {}
  @override
  Future<void> close() async {
    if (!controller.isClosed) await controller.close();
  }
}

void main() {
  testWidgets('móvil: abrir, editar, guardar y ejecutar usa la misma sesión', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final temporary = Directory.systemTemp.createTempSync('uqoder-widget-');
    final path = p.join(temporary.path, 'script.sh');
    File(path).writeAsStringSync('echo inicio\n');
    final session = WidgetTerminalSession();
    addTearDown(() async {
      await session.close();
      if (temporary.existsSync()) temporary.deleteSync(recursive: true);
    });

    await tester.runAsync(() async {
      await tester.pumpWidget(
        UqoderApp(
          workspaceRoot: temporary.path,
          sessionFactory: ({required cwd, command, columns = 80, rows = 24}) =>
              session,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();
    expect(find.text('En ejecución'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Archivos'));
    await tester.pump();
    expect(find.text('script.sh'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('script.sh'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    expect(find.text('Ejecutar'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'echo desde-la-prueba\n');
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.text('Ejecutar'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();

    expect(File(path).readAsStringSync(), 'echo desde-la-prueba\n');
    expect(session.writes, hasLength(1));
    expect(utf8.decode(session.writes.single), "sh '$path'\r");
    expect(find.text('En ejecución'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('escritorio: usa NavigationRail y no barra inferior', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final temporary = Directory.systemTemp.createTempSync('uqoder-wide-');
    final session = WidgetTerminalSession();
    addTearDown(() async {
      await session.close();
      if (temporary.existsSync()) temporary.deleteSync(recursive: true);
    });

    await tester.runAsync(() async {
      await tester.pumpWidget(
        UqoderApp(
          workspaceRoot: temporary.path,
          sessionFactory: ({required cwd, command, columns = 80, rows = 24}) =>
              session,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }, timeout: const Timeout(Duration(seconds: 30)));
}
