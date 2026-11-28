import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:uqoder/domain/entities/terminal_state.dart';
import 'package:uqoder/infrastructure/ffi_terminal_adapter.dart';

/// Mock de path_provider para controlar HOME y TMPDIR en las pruebas.
final class _FakePathProvider extends PathProviderPlatform {
  @override
  Future<String?> getApplicationDocumentsPath() async => '/tmp/uqoder-home-test';

  @override
  Future<String?> getTemporaryPath() async => '/tmp/uqoder-cache-test';
}

/// Prueba de integración del adaptador FFI contra la biblioteca Rust real.
///
/// Requiere `cargo build -p uqoder-ffi` (el CI lo hace antes de `flutter test`).
/// Comprueba que el PTY abre, ejecuta, devuelve salida y respeta el entorno
/// inyectado en el spawn (TERM=xterm-256color, PS1, HOME, LANG, TMPDIR).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  PathProviderPlatform.instance = _FakePathProvider();

  group('FfiTerminalAdapter (biblioteca nativa real)', () {
    test('abre una sesión, ejecuta un comando y lee su salida', () async {
      final adapter = FfiTerminalAdapter();
      final states = <TerminalState>[];
      final output = <int>[];
      final subState = adapter.state.listen(states.add);
      final subOutput = adapter.output.listen(output.addAll);

      await adapter.open(cwd: Directory.systemTemp.path);
      // Los streams broadcast entregan en microtareas posteriores al open.
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(
        states.any((state) => state.status == TerminalStatus.ready),
        isTrue,
      );

      // Pequeña espera para que el shell termine de arrancar antes de escribir.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      adapter.write(Uint8List.fromList(utf8.encode('echo UQODER_OK_123\n')));

      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        if (utf8.decode(output, allowMalformed: true).contains('UQODER_OK_123')) {
          break;
        }
      }
      final text = utf8.decode(output, allowMalformed: true);
      expect(text, contains('UQODER_OK_123'),
          reason: 'Salida recibida: ${text.replaceAll('\n', '\\n')}');

      await subState.cancel();
      await subOutput.cancel();
      await adapter.close();
    }, timeout: const Timeout(Duration(seconds: 30)));

    test('el entorno del spawn incluye TERM, HOME de la app y TMPDIR de caché', () async {
      final adapter = FfiTerminalAdapter();
      final output = <int>[];
      final sub = adapter.output.listen(output.addAll);

      await adapter.open(cwd: Directory.systemTemp.path);
      adapter.write(
        Uint8List.fromList(
          utf8.encode(
            'printf "TERM=%s HOME=%s TMPDIR=%s LANG=%s\\n" "\$TERM" "\$HOME" "\$TMPDIR" "\$LANG"\n',
          ),
        ),
      );

      final deadline = DateTime.now().add(const Duration(seconds: 10));
      String text = '';
      while (DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        text = utf8.decode(output, allowMalformed: true);
        if (text.contains('TERM=xterm-256color')) break;
      }
      expect(text, contains('TERM=xterm-256color'));
      // HOME y TMPDIR salen de path_provider (aquí mockeados), no del sistema.
      expect(text, contains('HOME=/tmp/uqoder-home-test'));
      expect(text, contains('TMPDIR=/tmp/uqoder-cache-test'));
      expect(text, contains('LANG=C.UTF-8'));

      await sub.cancel();
      await adapter.close();
    }, timeout: const Timeout(Duration(seconds: 30)));

    test('close es idempotente y write después de close falla con estado claro', () async {
      final adapter = FfiTerminalAdapter();
      await adapter.open(cwd: Directory.systemTemp.path);
      await adapter.close();
      await adapter.close(); // no debe lanzar
      expect(
        () => adapter.write(Uint8List.fromList(utf8.encode('x'))),
        throwsStateError,
      );
    }, timeout: const Timeout(Duration(seconds: 30)));
  });
}
