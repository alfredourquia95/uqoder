import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:uqoder/application/usecases/save_and_run.dart';
import 'package:uqoder/domain/entities/command.dart';
import 'package:uqoder/domain/entities/document.dart';

import 'fakes.dart';

/// Pruebas de [SaveAndRun]: guarda primero, verifica el intérprete con la
/// función inyectada y solo entonces escribe en el terminal.
void main() {
  late FakeWorkspacePort workspace;
  late FakeTerminalPort terminal;
  late Set<String> availableInterpreters;

  SaveAndRun buildUseCase() => SaveAndRun(
    workspace: workspace,
    terminal: terminal,
    interpreterAvailable: (executable) async =>
        availableInterpreters.contains(executable),
  );

  setUp(() {
    workspace = FakeWorkspacePort()..seedFile('/ws/run.py', 'print(1)\n');
    terminal = FakeTerminalPort();
    availableInterpreters = {'python3'};
  });

  test('guarda el archivo y envía el comando al terminal cuando el intérprete existe', () async {
    final document = Document(path: '/ws/run.py', text: 'print(2)\n');
    final result = await buildUseCase()(document);

    expect(result.ok, isTrue);
    expect(result.command?.executable, 'python3');
    // Primero se persiste el archivo nuevo…
    expect(workspace.files['/ws/run.py'], 'print(2)\n');
    // …y después se escribe la línea de comando con Enter.
    expect(terminal.writes, hasLength(1));
    expect(utf8.decode(terminal.writes.single), "python3 '/ws/run.py'\r");
  });

  test('si falta el intérprete no se ejecuta nada y el mensaje es claro', () async {
    availableInterpreters.clear();
    final document = Document(path: '/ws/run.py', text: 'print(3)\n');
    final result = await buildUseCase()(document);

    expect(result.ok, isFalse);
    expect(result.error, contains('python3'));
    expect(result.error, contains('PATH'));
    // El archivo sí se guardó, pero no se envió ningún comando al PTY.
    expect(workspace.files['/ws/run.py'], 'print(3)\n');
    expect(terminal.writes, isEmpty);
  });

  test('una extensión sin intérprete devuelve unsupported sin tocar el terminal', () async {
    final document = Document(path: '/ws/notes.txt', text: 'hola\n');
    workspace.seedFile('/ws/notes.txt', 'hola\n');
    final result = await buildUseCase()(document);

    expect(result.ok, isFalse);
    expect(result.error, contains('intérprete'));
    expect(terminal.writes, isEmpty);
  });

  test('runCommandForPath mapea extensiones a intérpretes', () {
    expect(runCommandForPath('/a/b.sh')?.executable, 'sh');
    expect(runCommandForPath('/a/b.py')?.executable, 'python3');
    expect(runCommandForPath('/a/b.js')?.executable, 'node');
    expect(runCommandForPath('/a/b.dart')?.executable, 'dart');
    expect(runCommandForPath('/a/b.rb')?.executable, 'ruby');
    expect(runCommandForPath('/a/b.pl')?.executable, 'perl');
    expect(runCommandForPath('/a/b.txt'), isNull);
  });

  test('shellQuote escapa comillas simples', () {
    expect(shellQuote("/tmp/it's.txt"), "'/tmp/it'\\''s.txt'");
    expect(shellQuote('simple'), "'simple'");
  });
}
