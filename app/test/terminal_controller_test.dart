import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:uqoder/src/terminal/terminal_controller.dart';
import 'package:uqoder/src/terminal/terminal_session.dart';

final class FakeTerminalSession implements TerminalSession {
  final controller = StreamController<List<int>>();
  final writes = <List<int>>[];
  final sizes = <(int, int)>[];
  bool alive = true;

  @override
  String get description => 'fake-shell';
  @override
  Stream<List<int>> get output => controller.stream;
  @override
  bool get isAlive => alive;
  @override
  void write(List<int> bytes) => writes.add(List.of(bytes));
  @override
  void resize(int columns, int rows) => sizes.add((columns, rows));

  @override
  Future<void> close() async {
    alive = false;
    if (!controller.isClosed) await controller.close();
  }
}

void main() {
  test(
    'envía entrada, decodifica UTF-8 fragmentado y detecta la salida',
    () async {
      final session = FakeTerminalSession();
      final controller = TerminalController(
        cwd: '/tmp',
        factory: ({required cwd, command, columns = 80, rows = 24}) => session,
      );
      await controller.start();
      expect(controller.status, TerminalStatus.ready);

      controller.runCommand("printf 'hola'");
      controller.terminal.textInput('ls');
      controller.terminal.resize(100, 30);
      expect(utf8.decode(session.writes[0]), "printf 'hola'\r");
      expect(utf8.decode(session.writes[1]), 'ls');
      expect(session.sizes.single, (100, 30));

      final bytes = utf8.encode('resultado 🦀');
      final split = bytes.length - 2;
      session.controller.add(bytes.sublist(0, split));
      await Future<void>.delayed(Duration.zero);
      session.controller.add(bytes.sublist(split));
      await Future<void>.delayed(Duration.zero);
      expect(controller.terminal.buffer.getText(), contains('resultado 🦀'));

      session.controller.add(const [0xff]);
      await Future<void>.delayed(Duration.zero);
      expect(controller.error, isNull);

      session.alive = false;
      await session.controller.close();
      await Future<void>.delayed(Duration.zero);
      expect(controller.status, TerminalStatus.exited);
      controller.dispose();
    },
  );

  test('reinicios concurrentes conservan solo la última sesión', () async {
    final sessions = <FakeTerminalSession>[];
    final controller = TerminalController(
      cwd: '/tmp',
      factory: ({required cwd, command, columns = 80, rows = 24}) {
        final session = FakeTerminalSession();
        sessions.add(session);
        return session;
      },
    );

    await Future.wait([controller.start(), controller.start()]);

    expect(sessions, hasLength(1));
    expect(controller.status, TerminalStatus.ready);
    expect(controller.description, 'fake-shell');
    controller.dispose();
  });

  test(
    'un fallo de apertura es visible y no cambia a un backend falso',
    () async {
      final controller = TerminalController(
        cwd: '/tmp',
        factory: ({required cwd, command, columns = 80, rows = 24}) {
          throw StateError('biblioteca ausente');
        },
      );

      await controller.start();

      expect(controller.status, TerminalStatus.error);
      expect(controller.error, contains('biblioteca ausente'));
      expect(controller.canAcceptInput, isFalse);
      expect(() => controller.runCommand('pwd'), throwsStateError);
      controller.dispose();
    },
  );
}
