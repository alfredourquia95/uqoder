@Timeout(Duration(seconds: 15))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:uqoder/src/terminal/native_session.dart';

void main() {
  test('Dart y Rust ejecutan un shell real en el cwd solicitado', () async {
    final temporary = await Directory.systemTemp.createTemp('uqoder-native-');
    NativeTerminalSession? session;
    try {
      session = NativeTerminalSession.open(
        cwd: temporary.path,
        command: '/bin/sh',
        columns: 100,
        rows: 30,
      );
      final received = <int>[];
      final done = Completer<void>();
      session.output.listen(
        received.addAll,
        onError: done.completeError,
        onDone: () {
          if (!done.isCompleted) done.complete();
        },
      );
      session.write(utf8.encode('stty -echo\r'));
      await Future<void>.delayed(const Duration(milliseconds: 150));
      session.write(utf8.encode("printf 'UQODER_%s\\n' 'PTY_OK'; pwd; exit\r"));

      await done.future;
      final output = utf8.decode(received, allowMalformed: true);
      expect(output, contains('UQODER_PTY_OK'));
      expect(output, contains(temporary.path));
      expect(session.isAlive, isFalse);
      await session.close();
      await session.close();
      session = null;
    } finally {
      await session?.close();
      if (await temporary.exists()) await temporary.delete(recursive: true);
    }
  });
}
