import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:xterm/xterm.dart' hide TerminalController, TerminalState;

import '../domain/entities/terminal_state.dart';
import '../domain/ports/terminal_port.dart';

/// Coordina el parser de xterm con un [TerminalPort].
///
/// La sesión real (proceso + PTY) vive detrás del puerto. Este controlador
/// conserva el [Terminal] para que la vista pueda reconstruirse sin perder el
/// scrollback ni volver a abrir el proceso. El decoder UTF-8 es incremental
/// para que un carácter dividido entre dos lecturas no se corrompa.
final class TerminalController extends ChangeNotifier {
  TerminalController({
    required this.port,
    required this.cwd,
    this.command,
    this.description = 'Terminal',
    this.columns = 80,
    this.rows = 24,
  });

  final TerminalPort port;
  final String cwd;
  final String? command;
  final String description;
  final int columns;
  final int rows;

  Terminal terminal = Terminal(maxLines: 5000);
  TerminalState _state = const TerminalState(TerminalStatus.starting);
  StreamSubscription<Uint8List>? _outputSubscription;
  StreamSubscription<TerminalState>? _stateSubscription;
  bool _disposed = false;
  bool _sessionActive = false;
  int _startSerial = 0;

  TerminalStatus get status => _state.status;
  String? get error => _state.error;
  bool get canAcceptInput => _state.canAcceptInput;

  /// Abre una sesión nueva. Si ya había una, la cierra antes de continuar.
  Future<void> start() async {
    final request = ++_startSerial;
    await _stopSession();
    if (_disposed || request != _startSerial) return;

    terminal = Terminal(maxLines: 5000);
    _state = const TerminalState(TerminalStatus.starting);
    notifyListeners();

    final sink = _TerminalStringSink(terminal);
    final decoder = const Utf8Decoder(allowMalformed: true)
        .startChunkedConversion(StringConversionSink.fromStringSink(sink));

    terminal.onOutput = _writeUserInput;
    terminal.onResize = (columns, rows, _, _) {
      try {
        port.resize(rows, columns);
      } on Object catch (exception) {
        _fail('No se pudo redimensionar el terminal: $exception');
      }
    };

    _stateSubscription = port.state.listen(
      (state) {
        if (_disposed || request != _startSerial) return;
        _state = state;
        notifyListeners();
      },
      onError: (Object exception) {
        if (_disposed || request != _startSerial) return;
        _fail('Falló el estado del terminal: $exception');
      },
    );

    _outputSubscription = port.output.listen(
      (bytes) {
        if (_disposed || request != _startSerial) return;
        decoder.add(bytes);
      },
      onError: (Object exception) {
        if (_disposed || request != _startSerial) return;
        _fail('Falló la lectura del proceso: $exception');
      },
      onDone: () {
        decoder.close();
        if (_disposed ||
            request != _startSerial ||
            _state.status == TerminalStatus.error) {
          return;
        }
        _state = const TerminalState(TerminalStatus.exited);
        notifyListeners();
      },
    );

    try {
      await port.open(cwd: cwd, command: command);
      if (_disposed || request != _startSerial) return;
      _sessionActive = true;
    } on Object catch (exception) {
      _fail('No se pudo iniciar el terminal: $exception');
    }
  }

  /// Escribe texto del teclado suave o de la fila de teclas extra.
  void writeUserInput(String value) {
    if (!canAcceptInput || value.isEmpty) return;
    try {
      port.write(Uint8List.fromList(utf8.encode(value)));
    } on Object catch (exception) {
      _fail('No se pudo escribir en el proceso: $exception');
    }
  }

  /// Envía un comando completo y pulsa Intro.
  void runCommand(String command) {
    if (!canAcceptInput) {
      throw StateError('El terminal no está disponible.');
    }
    port.write(Uint8List.fromList(utf8.encode('$command\r')));
  }

  /// Ajusta el PTY al tamaño del viewport.
  void resize(int columns, int rows) {
    try {
      port.resize(rows, columns);
    } on Object catch (exception) {
      _fail('No se pudo redimensionar el terminal: $exception');
    }
  }

  Future<void> restart() => start();

  void _writeUserInput(String value) => writeUserInput(value);

  void _fail(String message) {
    if (_disposed) return;
    _state = TerminalState(TerminalStatus.error, error: message);
    notifyListeners();
  }

  Future<void> _stopSession() async {
    await _stateSubscription?.cancel();
    _stateSubscription = null;
    await _outputSubscription?.cancel();
    _outputSubscription = null;
    // Solo se cierra el puerto si había una sesión abierta; así `close` del
    // adaptador se llama una única vez por apertura real.
    if (_sessionActive) {
      _sessionActive = false;
      await port.close();
    }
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

/// Adaptador mínimo para alimentar el parser de xterm desde un decoder UTF-8.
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
