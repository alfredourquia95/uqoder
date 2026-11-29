import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Test de arquitectura: escanea los imports de `lib/` y falla si una capa
/// viola las reglas de dependencias del sprint v0.2.
///
/// Reglas comprobadas:
///
/// - `domain`: Dart puro. Sin Flutter, sin `dart:io`, sin `dart:ffi` y sin
///   imports de otras capas del proyecto.
/// - `application`: solo `domain` (vía imports relativos o
///   `package:uqoder/domain/...`) más paquetes externos explícitos
///   (`flutter/foundation` para `ChangeNotifier`, `xterm` para el parser y
///   `path`). Sin `dart:io`, `dart:ffi`, infrastructure ni presentation.
/// - `presentation`: solo `domain`/`application` y paquetes externos de UI.
///   Prohibido `dart:ffi`, `dart:io` e importar `infrastructure`.
/// - `infrastructure`: puede usar `dart:io`/`dart:ffi`, pero no
///   `application` ni `presentation`.
/// - Ningún color, fuente o duración hardcodeados fuera de
///   `uqoder_tokens.dart` en domain/application/presentation (los intervalos
///   internos de infraestructura, como el sondeo FFI, no son tokens de diseño).
void main() {
  final libDir = Directory('lib');
  final dartFiles = libDir
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .toList();

  /// URIs de import/export de un archivo, sin comentarios de línea.
  List<String> importsOf(File file) {
    final uris = <String>[];
    for (final rawLine in file.readAsLinesSync()) {
      final line = rawLine.replaceAll(RegExp(r'//.*$'), '');
      final match = RegExp(
        "^\\s*(?:import|export)\\s+['\"]([^'\"]+)['\"]",
      ).firstMatch(line);
      if (match != null) uris.add(match.group(1)!);
    }
    return uris;
  }

  /// Capa de un archivo a partir de su ruta: `lib/<capa>/...`.
  String? layerOf(File file) {
    final segments = file.path.split(Platform.pathSeparator);
    final libIndex = segments.indexOf('lib');
    if (libIndex < 0 || segments.length <= libIndex + 1) return null;
    return segments[libIndex + 1];
  }

  /// Resuelve un import relativo a una ruta dentro de `lib/`.
  String? resolveRelative(File file, String uri) {
    final base = file.parent.path.split(Platform.pathSeparator);
    for (final segment in uri.split('/')) {
      if (segment == '.') continue;
      if (segment == '..') {
        if (base.isNotEmpty) base.removeLast();
      } else {
        base.add(segment);
      }
    }
    return base.join(Platform.pathSeparator);
  }

  group('reglas de dependencias entre capas', () {
    test('hay archivos en las cuatro capas', () {
      final layers = dartFiles.map(layerOf).toSet();
      expect(layers, containsAll(['domain', 'application', 'infrastructure', 'presentation']));
    });

    for (final file in dartFiles) {
      final layer = layerOf(file);
      if (layer == null) continue;
      test('${file.path} respeta la capa $layer', () {
        for (final uri in importsOf(file)) {
          final isRelative = !uri.startsWith('package:') && !uri.startsWith('dart:');
          final resolved = isRelative ? resolveRelative(file, uri) : uri;

          // Reglas comunes a todas las capas: nada de código viejo en src/.
          expect(resolved, isNot(contains('lib${Platform.pathSeparator}src')),
              reason: 'Hay que migrar el código de lib/src a la arquitectura hexagonal.');

          switch (layer) {
            case 'domain':
              expect(uri, isNot(contains('flutter')),
                  reason: 'domain no puede importar Flutter.');
              expect(uri, isNot(anyOf('dart:io', 'dart:ffi')),
                  reason: 'domain no puede usar dart:io ni dart:ffi.');
              if (uri.startsWith('package:uqoder/')) {
                expect(uri, startsWith('package:uqoder/domain/'),
                    reason: 'domain solo puede importar su propia capa.');
              }
            case 'application':
              expect(uri, isNot(anyOf('dart:io', 'dart:ffi')),
                  reason: 'application no puede usar dart:io ni dart:ffi; los adapters implementan los puertos.');
              expect(uri, isNot(contains('/infrastructure/')),
                  reason: 'application no puede importar infrastructure.');
              expect(uri, isNot(contains('/presentation/')),
                  reason: 'application no puede importar presentation.');
              if (isRelative) {
                // Dentro de application se puede importar su propia capa y
                // domain; nada de otras capas.
                final resolvedLayer = layerOf(File(resolved ?? ''));
                expect(
                  resolvedLayer == 'application' || resolvedLayer == 'domain',
                  isTrue,
                  reason: 'Los imports relativos de application solo pueden apuntar a application o domain. Recibido: $uri → $resolved',
                );
              } else if (uri.startsWith('dart:')) {
                // dart:async, dart:convert, etc. son Dart puro y ya se
                // prohibió dart:io/dart:ffi en la comprobación anterior.
              } else if (uri.startsWith('package:uqoder/')) {
                expect(uri, startsWith('package:uqoder/domain/'),
                    reason: 'application solo puede importar domain del proyecto.');
              } else {
                // Paquetes externos permitidos explícitamente en application.
                const allowed = ['package:flutter/foundation.dart', 'package:xterm/', 'package:path/'];
                expect(allowed.any(uri.startsWith), isTrue,
                    reason: 'Paquete externo no permitido en application: $uri');
              }
            case 'presentation':
              expect(uri, isNot(anyOf('dart:io', 'dart:ffi')),
                  reason: 'presentation no puede usar dart:io ni dart:ffi.');
              expect(uri, isNot(contains('/infrastructure/')),
                  reason: 'presentation no puede importar infrastructure; recibe los puertos por inyección.');
            case 'infrastructure':
              expect(uri, isNot(contains('/application/')),
                  reason: 'infrastructure no puede importar application.');
              expect(uri, isNot(contains('/presentation/')),
                  reason: 'infrastructure no puede importar presentation.');
              expect(uri, isNot(contains('flutter')),
                  reason: 'infrastructure no debe depender de Flutter.');
            default:
              break;
          }
        }
      });
    }
  });

  group('tokens de diseño', () {
    final tokensFile = File('lib/presentation/design_system/uqoder_tokens.dart');

    test('no hay colores, fuentes ni duraciones hardcodeados fuera de uqoder_tokens.dart', () {
      // Los tokens de diseño son responsabilidad de presentation; en
      // domain/application no debería haber ninguno, y en presentation solo
      // dentro de uqoder_tokens.dart.
      final scanned = dartFiles.where((file) {
        final layer = layerOf(file);
        if (layer == 'infrastructure' || layer == null) return false;
        return !file.path.endsWith('uqoder_tokens.dart');
      });

      final colorPattern = RegExp(r'(?<![A-Za-z])Color\s*\(\s*0x|(?<![A-Za-z])Colors\s*\.');
      final fontSizePattern = RegExp(r'fontSize\s*:');
      final fontFamilyPattern = RegExp(r"fontFamily\s*:\s*'");
      final durationPattern = RegExp(r'Duration\s*\(\s*(milliseconds|seconds|microseconds)\s*:');

      for (final file in scanned) {
        for (final rawLine in file.readAsLinesSync()) {
          final line = rawLine.replaceAll(RegExp(r'//.*$'), '');
          expect(colorPattern.hasMatch(line), isFalse,
              reason: '${file.path}: color hardcodeado fuera de uqoder_tokens.dart → $line');
          expect(fontSizePattern.hasMatch(line), isFalse,
              reason: '${file.path}: fontSize hardcodeado fuera de uqoder_tokens.dart → $line');
          expect(fontFamilyPattern.hasMatch(line), isFalse,
              reason: '${file.path}: fontFamily hardcodeada fuera de uqoder_tokens.dart → $line');
          expect(durationPattern.hasMatch(line), isFalse,
              reason: '${file.path}: duración hardcodeada fuera de uqoder_tokens.dart → $line');
        }
      }
    });

    test('uqoder_tokens.dart define los valores del sprint', () {
      final content = tokensFile.readAsStringSync();
      for (final expected in [
        '0xFF141414', // bg0
        '0xFF1B1B1B', // bg1
        '0xFF1F1F1F', // bg2
        '0xFF2A2A2A', // border
        '0xFFD4D4D4', // text
        '0xFF8A8A8A', // muted
        '0xFF3DDC97', // accent
        '0xFFF44747', // error
        '0xFFCCA700', // warn
        '0xFF89D185', // ok
        '0xFFFF5F57', // macClose
        '0xFFFEBC2E', // macMinimize
        '0xFF28C840', // macMaximize
        'JetBrainsMono',
        'Inter',
        '530', // cursor blink
      ]) {
        expect(content, contains(expected), reason: 'Falta $expected en uqoder_tokens.dart');
      }
    });
  });
}
