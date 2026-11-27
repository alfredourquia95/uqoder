import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;

import 'terminal_session.dart';

export 'terminal_session.dart';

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

final class NativeTerminalSession implements TerminalSession {
  NativeTerminalSession._(this._bindings, this._handle, this.description)
    : _readBuffer = calloc<Uint8>(_readCapacity) {
    _timer = Timer.periodic(const Duration(milliseconds: 16), (_) => _poll());
  }

  static const _readCapacity = 16 * 1024;

  final _NativeBindings _bindings;
  Pointer<UqoderSessionHandle>? _handle;
  final Pointer<Uint8> _readBuffer;
  final _output = StreamController<List<int>>();
  Timer? _timer;
  bool _done = false;
  bool _resourcesReleased = false;
  int _deadPolls = 0;

  @override
  final String description;

  static NativeTerminalSession open({
    required String cwd,
    String? command,
    int columns = 80,
    int rows = 24,
  }) {
    final bindings = _NativeBindings.load();
    final cwdBytes = utf8.encode(cwd);
    final commandBytes = command == null || command.trim().isEmpty
        ? const <int>[]
        : utf8.encode(command);
    final cwdPointer = calloc<Uint8>(cwdBytes.length);
    final commandPointer = commandBytes.isEmpty
        ? nullptr.cast<Uint8>()
        : calloc<Uint8>(commandBytes.length);
    final errorPointer = calloc<Uint8>(2048);
    final errorLength = calloc<IntPtr>();
    cwdPointer.asTypedList(cwdBytes.length).setAll(0, cwdBytes);
    if (commandBytes.isNotEmpty) {
      commandPointer.asTypedList(commandBytes.length).setAll(0, commandBytes);
    }
    try {
      final handle = bindings.open(
        cwdPointer,
        cwdBytes.length,
        commandPointer,
        commandBytes.length,
        rows,
        columns,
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
      return NativeTerminalSession._(
        bindings,
        handle,
        _descriptionFor(command),
      );
    } finally {
      calloc.free(cwdPointer);
      if (commandBytes.isNotEmpty) calloc.free(commandPointer);
      calloc.free(errorPointer);
      calloc.free(errorLength);
    }
  }

  static String _descriptionFor(String? command) {
    if (command != null && command.trim().isNotEmpty) return command.trim();
    final configured = Platform.environment['UQODER_SHELL'];
    if (configured != null && configured.trim().isNotEmpty) {
      return configured.trim();
    }
    if (Platform.isAndroid) return '/system/bin/sh';
    return Platform.environment['SHELL'] ?? '/bin/sh';
  }

  @override
  Stream<List<int>> get output => _output.stream;

  @override
  bool get isAlive {
    final handle = _handle;
    if (handle == null || _done) return false;
    return _bindings.isAlive(handle) == 1;
  }

  Pointer<UqoderSessionHandle> get _validHandle {
    final handle = _handle;
    if (handle == null) throw StateError('La sesión nativa está cerrada.');
    return handle;
  }

  @override
  void write(List<int> bytes) {
    if (bytes.isEmpty) return;
    final pointer = calloc<Uint8>(bytes.length);
    try {
      pointer.asTypedList(bytes.length).setAll(0, bytes);
      final status = _bindings.write(_validHandle, pointer, bytes.length);
      if (status != 0) {
        throw StateError('Rust rechazó la escritura (código $status).');
      }
    } finally {
      calloc.free(pointer);
    }
  }

  @override
  void resize(int columns, int rows) {
    if (columns <= 0 || rows <= 0 || columns > 65535 || rows > 65535) return;
    final status = _bindings.resize(_validHandle, rows, columns);
    if (status != 0) {
      throw StateError('Rust rechazó el nuevo tamaño (código $status).');
    }
  }

  void _poll() {
    if (_done || _handle == null) return;
    try {
      while (true) {
        final count = _bindings.read(_validHandle, _readBuffer, _readCapacity);
        if (count < 0) {
          throw StateError('Rust devolvió el error de lectura $count.');
        }
        if (count == 0) break;
        _output.add(Uint8List.fromList(_readBuffer.asTypedList(count)));
        if (count < _readCapacity) break;
      }
      final alive = _bindings.isAlive(_validHandle);
      if (alive < 0) {
        throw StateError('Rust devolvió el error de estado $alive.');
      }
      if (alive == 0) {
        // Give the reader thread a few polls to forward its final bytes.
        _deadPolls++;
        if (_deadPolls >= 3) _finish();
      } else {
        _deadPolls = 0;
      }
    } on Object catch (error, stackTrace) {
      if (!_output.isClosed) _output.addError(error, stackTrace);
      _finish();
    }
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _timer?.cancel();
    if (!_output.isClosed) unawaited(_output.close());
  }

  @override
  Future<void> close() async {
    if (_resourcesReleased) return;
    _resourcesReleased = true;
    _timer?.cancel();
    final handle = _handle;
    _handle = null;
    if (handle != null) {
      _bindings.close(handle);
      _bindings.free(handle);
    }
    calloc.free(_readBuffer);
    _done = true;
    if (!_output.isClosed) await _output.close();
  }
}
