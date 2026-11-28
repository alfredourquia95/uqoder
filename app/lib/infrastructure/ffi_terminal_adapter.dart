import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/entities/command.dart';
import '../domain/entities/terminal_state.dart';
import '../domain/ports/terminal_port.dart';

/// Handle opaco que devuelve la biblioteca Rust.
final class UqoderSessionHandle extends Opaque {}

typedef _OpenNative = Pointer<UqoderSessionHandle> Function(
  Pointer<Uint8>,
  IntPtr,
  Pointer<Uint8>,
  IntPtr,
  Uint16,
  Uint16,
  Pointer<Uint8>,
  IntPtr,
  Pointer<IntPtr>,
);
typedef _OpenDart = Pointer<UqoderSessionHandle> Function(
  Pointer<Uint8>,
  int,
  Pointer<Uint8>,
  int,
  int,
  int,
  Pointer<Uint8>,
  int,
  Pointer<IntPtr>,
);
typedef _WriteNative = Int32 Function(
  Pointer<UqoderSessionHandle>,
  Pointer<Uint8>,
  IntPtr,
);
typedef _WriteDart = int Function(
  Pointer<UqoderSessionHandle>,
  Pointer<Uint8>,
  int,
);
typedef _ReadNative = IntPtr Function(
  Pointer<UqoderSessionHandle>,
  Pointer<Uint8>,
  IntPtr,
);
typedef _ReadDart = int Function(
  Pointer<UqoderSessionHandle>,
  Pointer<Uint8>,
  int,
);
typedef _ResizeNative = Int32 Function(
  Pointer<UqoderSessionHandle>,
  Uint16,
  Uint16,
);
typedef _ResizeDart = int Function(Pointer<UqoderSessionHandle>, int, int);
typedef _AliveNative = Int32 Function(Pointer<UqoderSessionHandle>);
typedef _AliveDart = int Function(Pointer<UqoderSessionHandle>);
typedef _CloseNative = Int32 Function(Pointer<UqoderSessionHandle>);
typedef _CloseDart = int Function(Pointer<UqoderSessionHandle>);
typedef _FreeNative = Void Function(Pointer<UqoderSessionHandle>);
typedef _FreeDart = void Function(Pointer<UqoderSessionHandle>);

/// Envoltorio Dart de la ABI C de `uqoder-ffi`.
///
/// La biblioteca se carga una sola vez y se reutiliza entre sesiones. Si la
/// carga falla, el error se propaga para que la UI muestre el diagnóstico real
/// en lugar de simular un terminal.
final class _NativeBindings {
  _NativeBindings(this.library)
    : open = library.lookupFunction<_OpenNative, _OpenDart>(
        'uqoder_session_open',
      ),
      write = library.lookupFunction<_WriteNative, _WriteDart>(
        'uqoder_session_write',
      ),
      read = library.lookupFunction<_ReadNative, _ReadDart>(
        'uqoder_session_read',
      ),
      resize = library.lookupFunction<_ResizeNative, _ResizeDart>(
        'uqoder_session_resize',
      ),
      isAlive = library.lookupFunction<_AliveNative, _AliveDart>(
        'uqoder_session_is_alive',
      ),
      close = library.lookupFunction<_CloseNative, _CloseDart>(
        'uqoder_session_close',
      ),
      free = library.lookupFunction<_FreeNative, _FreeDart>(
        'uqoder_session_free',
      );

  final DynamicLibrary library;
  final _OpenDart open;
  final _WriteDart write;
  final _ReadDart read;
  final _ResizeDart resize;
  final _AliveDart isAlive;
  final _CloseDart close;
  final _FreeDart free;

  static _NativeBindings? _cached;

  static _NativeBindings load() => _cached ??= _NativeBindings(_openLibrary());

  static DynamicLibrary _openLibrary() {
    const fileName = 'libuqoder_ffi.so';
    final executableDirectory = p.dirname(Platform.resolvedExecutable);
    final candidates = <String>[
      ?Platform.environment['UQODER_NATIVE_LIBRARY'],
      if (Platform.isAndroid) fileName,
      if (Platform.isLinux) ...[
        p.join(executableDirectory, 'lib', fileName),
        p.join(executableDirectory, fileName),
        p.join(Directory.current.path, 'target', 'debug', fileName),
        p.join(Directory.current.path, '..', 'target', 'debug', fileName),
      ],
    ];
    final failures = <String>[];
    for (final candidate in candidates.toSet()) {
      try {
        return DynamicLibrary.open(candidate);
      } on Object catch (error) {
        failures.add('$candidate: $error');
      }
    }
    throw StateError(
      'No se pudo cargar el núcleo nativo. Compila uqoder-ffi o define '
      'UQODER_NATIVE_LIBRARY.\n${failures.join('\n')}',
    );
  }
}

/// Adaptador de [TerminalPort] que habla con `uqoder-ffi` mediante `dart:ffi`.
///
/// El sondeo de salida ocurre cada 16 ms y no bloquea el isolate de UI. El
/// proceso real, el PTY y su ciclo de vida siguen siendo responsabilidad de
/// Rust; este archivo solo traduce bytes y estados.
final class FfiTerminalAdapter implements TerminalPort {
  FfiTerminalAdapter({this.command});

  /// Comando opcional que se usa cuando [open] no recibe uno.
  final String? command;

  static const _readCapacity = 16 * 1024;
  static const _pollInterval = Duration(milliseconds: 16);

  _NativeBindings? _bindings;
  Pointer<UqoderSessionHandle>? _handle;
  final Pointer<Uint8> _readBuffer = calloc<Uint8>(_readCapacity);
  final _output = StreamController<Uint8List>.broadcast();
  final _state = StreamController<TerminalState>.broadcast();
  Timer? _timer;
  bool _done = true;
  int _deadPolls = 0;

  /// Etiqueta legible del comando que se abrirá.
  String get description => (command ?? _defaultShell()).trim();

  @override
  Stream<Uint8List> get output => _output.stream;

  @override
  Stream<TerminalState> get state => _state.stream;

  @override
  Future<void> open({required String cwd, String? command}) async {
    if (_handle != null) {
      throw StateError('La sesión nativa ya está abierta.');
    }
    _state.add(const TerminalState(TerminalStatus.starting));
    try {
      final bindings = _bindings ??= _NativeBindings.load();
      final requested = (command ?? this.command)?.trim();
      final shellCommand = await _withEnvironment(
        requested == null || requested.isEmpty ? null : requested,
      );
      final cwdBytes = utf8.encode(cwd);
      final commandBytes = utf8.encode(shellCommand);
      final cwdPointer = calloc<Uint8>(cwdBytes.length);
      final commandPointer = calloc<Uint8>(commandBytes.length);
      final errorPointer = calloc<Uint8>(2048);
      final errorLength = calloc<IntPtr>();
      cwdPointer.asTypedList(cwdBytes.length).setAll(0, cwdBytes);
      commandPointer.asTypedList(commandBytes.length).setAll(0, commandBytes);
      try {
        final handle = bindings.open(
          cwdPointer,
          cwdBytes.length,
          commandPointer,
          commandBytes.length,
          24,
          80,
          errorPointer,
          2048,
          errorLength,
        );
        if (handle == nullptr) {
          final message = utf8.decode(
            errorPointer.asTypedList(errorLength.value),
            allowMalformed: true,
          );
          throw StateError(
            message.isEmpty ? 'Rust rechazó la apertura del PTY.' : message,
          );
        }
        _handle = handle;
        _done = false;
        _deadPolls = 0;
        _timer = Timer.periodic(_pollInterval, (_) => _poll());
        _state.add(const TerminalState(TerminalStatus.ready));
      } finally {
        calloc.free(cwdPointer);
        calloc.free(commandPointer);
        calloc.free(errorPointer);
        calloc.free(errorLength);
      }
    } on Object catch (error) {
      _state.add(
        TerminalState(
          TerminalStatus.error,
          error: 'No se pudo abrir el PTY: $error',
        ),
      );
      rethrow;
    }
  }

  @override
  void write(Uint8List bytes) {
    if (bytes.isEmpty) return;
    final handle = _validHandle;
    final pointer = calloc<Uint8>(bytes.length);
    try {
      pointer.asTypedList(bytes.length).setAll(0, bytes);
      final status = _bindings!.write(handle, pointer, bytes.length);
      if (status != 0) {
        throw StateError('Rust rechazó la escritura (código $status).');
      }
    } finally {
      calloc.free(pointer);
    }
  }

  @override
  void resize(int rows, int cols) {
    if (cols <= 0 || rows <= 0 || cols > 65535 || rows > 65535) return;
    final status = _bindings!.resize(_validHandle, rows, cols);
    if (status != 0) {
      throw StateError('Rust rechazó el nuevo tamaño (código $status).');
    }
  }

  Pointer<UqoderSessionHandle> get _validHandle {
    final handle = _handle;
    if (handle == null) throw StateError('La sesión nativa está cerrada.');
    return handle;
  }

  void _poll() {
    if (_done || _handle == null) return;
    try {
      while (true) {
        final count = _bindings!.read(_validHandle, _readBuffer, _readCapacity);
        if (count < 0) {
          throw StateError('Rust devolvió el error de lectura $count.');
        }
        if (count == 0) break;
        _output.add(Uint8List.fromList(_readBuffer.asTypedList(count)));
        if (count < _readCapacity) break;
      }
      final alive = _bindings!.isAlive(_validHandle);
      if (alive < 0) {
        throw StateError('Rust devolvió el error de estado $alive.');
      }
      if (alive == 0) {
        // El hilo lector puede tener bytes finales pendientes; esperamos unos
        // ciclos antes de declarar el proceso terminado.
        _deadPolls++;
        if (_deadPolls >= 3) _finish(TerminalStatus.exited);
      } else {
        _deadPolls = 0;
      }
    } on Object catch (error, stackTrace) {
      if (!_output.isClosed) _output.addError(error, stackTrace);
      _finish(
        TerminalStatus.error,
        error: 'Falló la sesión del terminal: $error',
      );
    }
  }

  void _finish(TerminalStatus status, {String? error}) {
    if (_done) return;
    _done = true;
    _timer?.cancel();
    _timer = null;
    _state.add(TerminalState(status, error: error));
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    _timer = null;
    _done = true;
    final handle = _handle;
    _handle = null;
    if (handle != null) {
      _bindings?.close(handle);
      _bindings?.free(handle);
    }
    // Los streams se mantienen abiertos para que el mismo adaptador pueda
    // reabrirse al reiniciar el terminal. El ciclo de vida lo controla el
    // TerminalController, que cancela su suscripción antes de llamar aquí.
  }

  /// Construye el comando que ejecuta `env` con el entorno del producto.
  ///
  /// No se modifica la ABI de Rust: `env` recibe las variables y después el
  /// shell real. Así `TERM`, `HOME`, `PS1`, `LANG` y `TMPDIR` llegan al proceso
  /// sin cambiar la firma de `uqoder_session_open`.
  Future<String> _withEnvironment(String? command) async {
    final shell = command ?? _defaultShell();
    final home = await _homeDirectory();
    final temporary = await _temporaryDirectory();
    final environment = <String, String>{
      'TERM': 'xterm-256color',
      'HOME': home,
      'PS1': r'${PWD##*/} $ ',
      'LANG': 'C.UTF-8',
      'TMPDIR': temporary,
    };
    final assignments = environment.entries
        .map((entry) => '${entry.key}=${shellQuote(entry.value)}')
        .join(' ');
    return '${_envExecutable()} $assignments $shell';
  }

  Future<String> _homeDirectory() async {
    try {
      return (await getApplicationDocumentsDirectory()).path;
    } on Object {
      return Platform.environment['HOME'] ?? Directory.systemTemp.path;
    }
  }

  Future<String> _temporaryDirectory() async {
    try {
      return (await getTemporaryDirectory()).path;
    } on Object {
      return Directory.systemTemp.path;
    }
  }

  String _envExecutable() {
    if (Platform.isAndroid) return '/system/bin/env';
    for (final candidate in const ['/usr/bin/env', '/bin/env']) {
      if (File(candidate).existsSync()) return candidate;
    }
    return 'env';
  }

  String _defaultShell() {
    final configured = Platform.environment['UQODER_SHELL'];
    if (configured != null && configured.trim().isNotEmpty) {
      return configured;
    }
    if (Platform.isAndroid) return '/system/bin/sh';
    final shell = Platform.environment['SHELL'];
    return shell != null && shell.trim().isNotEmpty ? shell : '/bin/sh';
  }
}
