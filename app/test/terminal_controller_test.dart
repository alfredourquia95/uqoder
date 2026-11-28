import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:uqoder/application/terminal_controller.dart';
import 'package:uqoder/domain/entities/terminal_state.dart';

import 'fakes.dart';

/// Pruebas del [TerminalController] sobre un [FakeTerminalPort]: apertura
/// única, decodificación UTF-8 fragmentada, escritura, resize y estado.
void main() {
  late FakeTerminalPort port;
  late TerminalController controller;

  setUp(() {
    port = FakeTerminalPort();
    controller = TerminalController(port: port, cwd: '/ws');
  });

  tearDown(() => controller.dispose());

  test('start abre el puerto una vez con el cwd indicado', () async {
    await controller.start();
    expect(port.openCount, 1);
    expect(port.openedCwd, '/ws');
    expect(controller.status, TerminalStatus.ready);
    expect(controller.canAcceptInput, isTrue);
  });

  test('la salida UTF-8 dividida en varios paquetes se decodifica entera', () async {
    await controller.start();
    final bytes = utf8.encode('resultado 🦀\n');
    final split = bytes.length - 2;
    port.emitOutput(bytes.sublist(0, split));
    await Future<void>.delayed(Duration.zero);
    port.emitOutput(bytes.sublist(split));
    await Future<void>.delayed(Duration.zero);
    expect(controller.terminal.buffer.getText(), contains('resultado 🦀'));
  });

  test('runCommand añade retorno de carro y writeUserInput escribe texto', () async {
    await controller.start();
    controller.runCommand('ls -la');
    controller.writeUserInput('hola');
    expect(utf8.decode(port.writes[0]), 'ls -la\r');
    expect(utf8.decode(port.writes[1]), 'hola');
  });

  test('resize llega al puerto como (filas, columnas)', () async {
    await controller.start();
    controller.resize(120, 40); // (columnas, filas) como lo usa la vista
    expect(port.sizes.single, (40, 120));
  });

  test('cuando el proceso termina, el estado pasa a exited', () async {
    await controller.start();
    port.emitState(const TerminalState(TerminalStatus.exited));
    await Future<void>.delayed(Duration.zero);
    expect(controller.status, TerminalStatus.exited);
    expect(controller.canAcceptInput, isFalse);
  });

  test('un error del puerto se refleja en el estado con diagnóstico', () async {
    await controller.start();
    port.emitState(
      const TerminalState(TerminalStatus.error, error: 'PTY roto'),
    );
    await Future<void>.delayed(Duration.zero);
    expect(controller.status, TerminalStatus.error);
    expect(controller.error, 'PTY roto');
  });

  test('start hace close de la sesión anterior antes de reabrir', () async {
    await controller.start();
    await controller.start();
    expect(port.openCount, 2);
    expect(port.closeCount, 1);
  });
}
