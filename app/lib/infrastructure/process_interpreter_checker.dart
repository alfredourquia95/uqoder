import 'dart:io';

import 'package:path/path.dart' as p;

/// Comprueba si un intérprete existe en el PATH antes de ejecutarlo.
///
/// El caso de uso [SaveAndRun] recibe esta función inyectada desde `main`, de
/// modo que la capa de aplicación no necesita `dart:io`. Primero usa `which`,
/// que es la herramienta estándar, y si no está disponible recorre el PATH a
/// mano.
final class ProcessInterpreterChecker {
  const ProcessInterpreterChecker();

  Future<bool> isAvailable(String executable) async {
    if (executable.trim().isEmpty) return false;
    try {
      final result = await Process.run('which', [executable]);
      if (result.exitCode == 0 &&
          result.stdout.toString().trim().isNotEmpty) {
        return true;
      }
    } on Object {
      // `which` puede no existir en entornos mínimos; se usa el fallback.
    }

    final path = Platform.environment['PATH'];
    if (path == null || path.isEmpty) return false;
    for (final directory in path.split(Platform.isWindows ? ';' : ':')) {
      if (directory.isEmpty) continue;
      final candidate = File(p.join(directory, executable));
      if (candidate.existsSync()) return true;
    }
    return false;
  }
}
