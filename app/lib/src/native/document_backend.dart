import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

final class NativeDocumentHandle extends Opaque {}

typedef FromUtf8Native = Pointer<NativeDocumentHandle> Function(
  Pointer<Uint8>,
  IntPtr,
);
typedef FromUtf8Dart = Pointer<NativeDocumentHandle> Function(
  Pointer<Uint8>,
  int,
);
typedef FreeNative = Void Function(Pointer<NativeDocumentHandle>);
typedef FreeDart = void Function(Pointer<NativeDocumentHandle>);
typedef LengthNative = IntPtr Function(Pointer<NativeDocumentHandle>);
typedef LengthDart = int Function(Pointer<NativeDocumentHandle>);
typedef RevisionNative = Uint64 Function(Pointer<NativeDocumentHandle>);
typedef RevisionDart = int Function(Pointer<NativeDocumentHandle>);
typedef DirtyNative = Uint8 Function(Pointer<NativeDocumentHandle>);
typedef DirtyDart = int Function(Pointer<NativeDocumentHandle>);
typedef ReplaceNative = Int32 Function(
  Pointer<NativeDocumentHandle>,
  IntPtr,
  IntPtr,
  Pointer<Uint8>,
  IntPtr,
);
typedef ReplaceDart = int Function(
  Pointer<NativeDocumentHandle>,
  int,
  int,
  Pointer<Uint8>,
  int,
);
typedef TextNative = Pointer<Uint8> Function(
  Pointer<NativeDocumentHandle>,
  Pointer<IntPtr>,
);
typedef TextDart = Pointer<Uint8> Function(
  Pointer<NativeDocumentHandle>,
  Pointer<IntPtr>,
);
typedef StringFreeNative = Void Function(Pointer<Uint8>, IntPtr);
typedef StringFreeDart = void Function(Pointer<Uint8>, int);
typedef MarkSavedNative = Int32 Function(Pointer<NativeDocumentHandle>);
typedef MarkSavedDart = int Function(Pointer<NativeDocumentHandle>);

final class NativeDocumentBindings {
  NativeDocumentBindings(this.library)
    : fromUtf8 = library.lookupFunction<FromUtf8Native, FromUtf8Dart>(
        'uqoder_document_from_utf8',
      ),
      free = library.lookupFunction<FreeNative, FreeDart>(
        'uqoder_document_free',
      ),
      lenBytes = library.lookupFunction<LengthNative, LengthDart>(
        'uqoder_document_len_bytes',
      ),
      lenLines = library.lookupFunction<LengthNative, LengthDart>(
        'uqoder_document_len_lines',
      ),
      revision = library.lookupFunction<RevisionNative, RevisionDart>(
        'uqoder_document_revision',
      ),
      isDirty = library.lookupFunction<DirtyNative, DirtyDart>(
        'uqoder_document_is_dirty',
      ),
      replace = library.lookupFunction<ReplaceNative, ReplaceDart>(
        'uqoder_document_replace',
      ),
      text = library.lookupFunction<TextNative, TextDart>(
        'uqoder_document_text',
      ),
      stringFree = library.lookupFunction<StringFreeNative, StringFreeDart>(
        'uqoder_document_string_free',
      ),
      markSaved = library.lookupFunction<MarkSavedNative, MarkSavedDart>(
        'uqoder_document_mark_saved',
      );

  final DynamicLibrary library;
  final FromUtf8Dart fromUtf8;
  final FreeDart free;
  final LengthDart lenBytes;
  final LengthDart lenLines;
  final RevisionDart revision;
  final DirtyDart isDirty;
  final ReplaceDart replace;
  final TextDart text;
  final StringFreeDart stringFree;
  final MarkSavedDart markSaved;

  static NativeDocumentBindings? _cached;
  static var _loadAttempted = false;

  static NativeDocumentBindings? tryLoad() {
    if (_loadAttempted) return _cached;
    _loadAttempted = true;
    final candidates = <String>[
      ?Platform.environment['UQODER_NATIVE_LIBRARY'],
      if (Platform.isLinux) ...[
        'libuqoder_ffi.so',
        '../target/debug/libuqoder_ffi.so',
        'target/debug/libuqoder_ffi.so',
        'native/libuqoder_ffi.so',
      ],
      if (Platform.isMacOS) ...[
        'libuqoder_ffi.dylib',
        '../target/debug/libuqoder_ffi.dylib',
        'target/debug/libuqoder_ffi.dylib',
      ],
      if (Platform.isWindows) ...[
        'uqoder_ffi.dll',
        '../target/debug/uqoder_ffi.dll',
        'target/debug/uqoder_ffi.dll',
      ],
      if (Platform.isAndroid) 'libuqoder_ffi.so',
    ];
    for (final candidate in candidates) {
      try {
        _cached = NativeDocumentBindings(DynamicLibrary.open(candidate));
        return _cached;
      } on Object {
        // Try the next location; the UI reports the fallback explicitly.
      }
    }
    return null;
  }
}

abstract interface class DocumentBackend {
  String get text;
  int get lengthBytes;
  int get lineCount;
  int get revision;
  bool get isDirty;
  bool get isNative;
  void replaceAll(String value);
  void markSaved();
  void dispose();
}

DocumentBackend createDocumentBackend(String initialText) {
  return NativeDocumentBackend.tryCreate(initialText) ??
      MemoryDocumentBackend(initialText);
}

final class NativeDocumentBackend implements DocumentBackend {
  NativeDocumentBackend._(this._bindings, this._handle);

  final NativeDocumentBindings _bindings;
  Pointer<NativeDocumentHandle>? _handle;

  static NativeDocumentBackend? tryCreate(String initialText) {
    final bindings = NativeDocumentBindings.tryLoad();
    if (bindings == null) return null;
    final bytes = utf8.encode(initialText);
    final pointer = calloc<Uint8>(bytes.length);
    pointer.asTypedList(bytes.length).setAll(0, bytes);
    final handle = bindings.fromUtf8(pointer, bytes.length);
    calloc.free(pointer);
    if (handle == nullptr) return null;
    return NativeDocumentBackend._(bindings, handle);
  }

  Pointer<NativeDocumentHandle> get _validHandle {
    final handle = _handle;
    if (handle == null) throw StateError('Document has been disposed');
    return handle;
  }

  @override
  bool get isNative => true;

  @override
  int get lengthBytes => _bindings.lenBytes(_validHandle);

  @override
  int get lineCount => _bindings.lenLines(_validHandle);

  @override
  int get revision => _bindings.revision(_validHandle);

  @override
  bool get isDirty => _bindings.isDirty(_validHandle) != 0;

  @override
  String get text {
    final length = calloc<IntPtr>();
    final pointer = _bindings.text(_validHandle, length);
    try {
      if (pointer == nullptr) return '';
      return utf8.decode(pointer.asTypedList(length.value));
    } finally {
      _bindings.stringFree(pointer, length.value);
      calloc.free(length);
    }
  }

  @override
  void replaceAll(String value) {
    final bytes = utf8.encode(value);
    final pointer = calloc<Uint8>(bytes.length);
    pointer.asTypedList(bytes.length).setAll(0, bytes);
    try {
      final status = _bindings.replace(
        _validHandle,
        0,
        lengthBytes,
        pointer,
        bytes.length,
      );
      if (status != 0) {
        throw StateError('Rust document replace failed with status $status');
      }
    } finally {
      calloc.free(pointer);
    }
  }

  @override
  void markSaved() {
    final status = _bindings.markSaved(_validHandle);
    if (status != 0) throw StateError('Could not mark document as saved');
  }

  @override
  void dispose() {
    final handle = _handle;
    if (handle == null) return;
    _bindings.free(handle);
    _handle = null;
  }
}

final class MemoryDocumentBackend implements DocumentBackend {
  MemoryDocumentBackend(this._text);

  String _text;
  var _revision = 0;
  var _dirty = false;
  var _disposed = false;

  void _checkDisposed() {
    if (_disposed) throw StateError('Document has been disposed');
  }

  @override
  bool get isNative => false;

  @override
  String get text {
    _checkDisposed();
    return _text;
  }

  @override
  int get lengthBytes {
    _checkDisposed();
    return utf8.encode(_text).length;
  }

  @override
  int get lineCount {
    _checkDisposed();
    return _text.split('\n').length;
  }

  @override
  int get revision {
    _checkDisposed();
    return _revision;
  }

  @override
  bool get isDirty {
    _checkDisposed();
    return _dirty;
  }

  @override
  void replaceAll(String value) {
    _checkDisposed();
    _text = value;
    _revision++;
    _dirty = true;
  }

  @override
  void markSaved() {
    _checkDisposed();
    _dirty = false;
  }

  @override
  void dispose() {
    _disposed = true;
  }
}
