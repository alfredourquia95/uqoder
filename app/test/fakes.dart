import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:uqoder/domain/entities/file_node.dart';
import 'package:uqoder/domain/entities/terminal_state.dart';
import 'package:uqoder/domain/ports/terminal_port.dart';
import 'package:uqoder/domain/ports/workspace_port.dart';

/// Implementación en memoria de [WorkspacePort] para pruebas.
///
/// Guarda archivos en un mapa ruta → contenido y carpetas en un conjunto.
/// Registra cuántas escrituras atómicas se hicieron para poder verificarlas.
final class FakeWorkspacePort implements WorkspacePort {
  FakeWorkspacePort({Map<String, String>? files, Set<String>? directories})
    : files = files ?? {},
      directories = directories ?? {};

  /// Contenido de cada archivo simulado.
  final Map<String, String> files;

  /// Rutas de carpetas simuladas.
  final Set<String> directories;

  /// Número de escrituras atómicas realizadas.
  int atomicWrites = 0;

  /// Última ruta escrita atómicamente.
  String? lastWrittenPath;

  void seedFile(String path, String content) {
    files[path] = content;
    directories.add(p.dirname(path));
  }

  @override
  Future<List<FileNode>> list(String path) async {
    final entries = <FileNode>[];
    final all = {...files.keys, ...directories};
    for (final entity in all) {
      if (p.dirname(entity) != path) continue;
      entries.add(
        FileNode(
          path: entity,
          name: p.basename(entity),
          isDirectory: directories.contains(entity),
        ),
      );
    }
    entries.sort((a, b) {
      if (a.isDirectory != b.isDirectory) return a.isDirectory ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return entries;
  }

  @override
  Future<String> readUtf8(String path) async {
    final content = files[path];
    if (content == null) throw StateError('No existe: $path');
    return content;
  }

  @override
  Future<void> writeAtomic(String path, String content) async {
    atomicWrites++;
    lastWrittenPath = path;
    files[path] = content;
    directories.add(p.dirname(path));
  }

  @override
  Future<void> createFile(String path) async {
    if (files.containsKey(path) || directories.contains(path)) {
      throw StateError('Ya existe: $path');
    }
    files[path] = '';
    directories.add(p.dirname(path));
  }

  @override
  Future<void> createDir(String path) async {
    if (files.containsKey(path) || directories.contains(path)) {
      throw StateError('Ya existe: $path');
    }
    directories.add(path);
  }

  @override
  Future<bool> exists(String path) async {
    return files.containsKey(path) || directories.contains(path);
  }
}

/// Implementación en memoria de [TerminalPort] para pruebas.
///
/// Cuenta cuántas veces se abrió y cerró la sesión, y graba todo lo que se
/// escribe, para poder afirmar que la sesión sobrevive a los cambios de vista.
final class FakeTerminalPort implements TerminalPort {
  FakeTerminalPort();

  final StreamController<Uint8List> outputController =
      StreamController<Uint8List>.broadcast();
  final StreamController<TerminalState> stateController =
      StreamController<TerminalState>.broadcast();

  /// Veces que se llamó a [open].
  int openCount = 0;

  /// Veces que se llamó a [close].
  int closeCount = 0;

  /// Directorio con el que se abrió la sesión.
  String? openedCwd;

  /// Comando con el que se abrió la sesión.
  String? openedCommand;

  /// Bytes escritos, en orden.
  final List<Uint8List> writes = [];

  /// Tamaños (filas, columnas) recibidos.
  final List<(int, int)> sizes = [];

  @override
  Stream<Uint8List> get output => outputController.stream;

  @override
  Stream<TerminalState> get state => stateController.stream;

  @override
  void write(Uint8List bytes) {
    writes.add(Uint8List.fromList(bytes));
  }

  @override
  void resize(int rows, int cols) {
    sizes.add((rows, cols));
  }

  @override
  Future<void> open({required String cwd, String? command}) async {
    openCount++;
    openedCwd = cwd;
    openedCommand = command;
    stateController.add(const TerminalState(TerminalStatus.ready));
  }

  @override
  Future<void> close() async {
    closeCount++;
  }

  /// Simula la salida del proceso.
  void emitOutput(List<int> bytes) {
    outputController.add(Uint8List.fromList(bytes));
  }

  /// Simula un cambio de estado del proceso.
  void emitState(TerminalState state) {
    stateController.add(state);
  }
}

/// Drena los mensajes pendientes del motor (p. ej. `fontsChange`, que el
/// engine de `flutter test` envía al cargar fuentes) y les da un frame.
///
/// Sin esto, los tests que montan widgets con animaciones o fuentes propias
/// (como `CodeForge`) terminan con un callback transitorio pendiente y el
/// binding acusa «an animation is still running».
Future<void> drainEngineMessages(WidgetTester tester) async {
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}
