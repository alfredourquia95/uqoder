import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:xterm/xterm.dart';

import 'terminal_session.dart';

enum TerminalStatus { starting, ready, exited, error }

final class TerminalController extends ChangeNotifier {
  TerminalController({required this.cwd, required this.factory});

  final String cwd;
  final TerminalSessionFactory factory;

  Terminal terminal = Terminal(maxLines: 5000);
  TerminalStatus status = TerminalStatus.starting;
  String? error;
  TerminalSession? _session;
  StreamSubscription<List<int>>? _subscription;
  bool _disposed = false;
  int _startSerial = 0;

  String get description => _session?.description ?? 'Shell del sistema';
  bool get canAcceptInput => status == TerminalStatus.ready;

  Future<void> start() async {
    final request = ++_startSerial;
    await _stopSession();
    if (_disposed || request != _startSerial) return;
    terminal = Terminal(maxLines: 5000);
    status = TerminalStatus.starting;
    error = null;
    notifyListeners();
    try {
      final session = factory(cwd: cwd, columns: 80, rows: 24);
      if (_disposed || request != _startSerial) {
        await session.close();
        return;
      }
      _session = session;
      final sink = _TerminalStringSink(terminal);
      final decoderInput = const Utf8Decoder(allowMalformed: true)
          .startChunkedConversion(StringConversionSink.fromStringSink(sink));
      terminal.onOutput = _writeUserInput;
      terminal.onResize = (columns, rows, _, _) {
        try {
          _session?.resize(columns, rows);
        } on Object catch (exception) {
          _fail('No se pudo redimensionar el terminal: $exception');
        }
      };
      _subscription = session.output.listen(
        decoderInput.add,
        onError: (Object exception) {
          _fail('Falló la lectura del proceso: $exception');
        },
        onDone: () {
          decoderInput.close();
          if (!_disposed &&
              request == _startSerial &&
              status != TerminalStatus.error) {
            status = TerminalStatus.exited;
            notifyListeners();
          }
        },
      );
      status = TerminalStatus.ready;
      notifyListeners();
    } on Object catch (exception) {
      _fail('No se pudo iniciar el terminal: $exception');
    }
  }

  void runCommand(String command) {
    if (!canAcceptInput) {
      throw StateError('El terminal no está disponible.');
    }
    _session!.write(utf8.encode('$command\r'));
  }

  Future<void> restart() => start();

  void _writeUserInput(String value) {
    try {
      _session?.write(utf8.encode(value));
    } on Object catch (exception) {
      _fail('No se pudo escribir en el proceso: $exception');
    }
  }

  void _fail(String message) {
    if (_disposed) return;
    error = message;
    status = TerminalStatus.error;
    notifyListeners();
  }

  Future<void> _stopSession() async {
    await _subscription?.cancel();
    _subscription = null;
    final session = _session;
    _session = null;
    if (session != null) await session.close();
  }

  @override
  void dispose() {
    _disposed = true;
    _startSerial++;
    terminal.onOutput = null;
    terminal.onResize = null;
    unawaited(_stopSession());
    super.dispose();
  }
}

final class _TerminalStringSink implements StringSink {
  _TerminalStringSink(this.terminal);

  final Terminal terminal;

  @override
  void write(Object? object) => terminal.write(object.toString());

  @override
  void writeAll(Iterable<dynamic> objects, [String separator = '']) {
    terminal.write(objects.join(separator));
  }

  @override
  void writeCharCode(int charCode) {
    terminal.write(String.fromCharCode(charCode));
  }

  @override
  void writeln([Object? object = '']) {
    terminal.write('$object\n');
  }
}
