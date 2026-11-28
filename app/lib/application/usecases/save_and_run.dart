import 'dart:convert';
import 'dart:typed_data';

import '../../domain/entities/command.dart';
import '../../domain/entities/document.dart';
import '../../domain/ports/terminal_port.dart';
import '../../domain/ports/workspace_port.dart';

/// Firma inyectada desde infraestructura para comprobar un intérprete.
typedef InterpreterAvailable = Future<bool> Function(String executable);

/// Resultado de intentar guardar y ejecutar un documento.
final class SaveAndRunResult {
  const SaveAndRunResult._({
    required this.ok,
    this.command,
    this.error,
  });

  const SaveAndRunResult.success(RunCommand command)
    : this._(ok: true, command: command);

  const SaveAndRunResult.unsupported()
    : this._(ok: false, error: 'Este tipo de archivo no tiene intérprete.');

  const SaveAndRunResult.missingInterpreter(String executable)
    : this._(
        ok: false,
        error: 'No se encontró «$executable». Instálalo o revisa el PATH.',
      );

  const SaveAndRunResult.failure(String error)
    : this._(ok: false, error: error);

  /// `true` si el archivo se guardó y el comando se envió al terminal.
  final bool ok;

  /// Comando que se ejecutó, cuando [ok] es `true`.
  final RunCommand? command;

  /// Mensaje claro para la UI cuando [ok] es `false`.
  final String? error;
}

/// Caso de uso: guardar, verificar el intérprete y enviar el comando.
///
/// El orden importa: primero se persiste el archivo para que el intérprete lea
/// la versión nueva; después se comprueba que el ejecutable exista; solo si
/// ambas cosas salen bien se escribe en el [TerminalPort].
final class SaveAndRun {
  const SaveAndRun({
    required this.workspace,
    required this.terminal,
    required this.interpreterAvailable,
    this.commandForPath = runCommandForPath,
  });

  final WorkspacePort workspace;
  final TerminalPort terminal;
  final InterpreterAvailable interpreterAvailable;
  final RunCommand? Function(String path) commandForPath;

  Future<SaveAndRunResult> call(Document document) async {
    await workspace.writeAtomic(document.path, document.text);

    final command = commandForPath(document.path);
    if (command == null) return const SaveAndRunResult.unsupported();

    if (!await interpreterAvailable(command.executable)) {
      return SaveAndRunResult.missingInterpreter(command.executable);
    }

    terminal.write(
      Uint8List.fromList(utf8.encode('${command.shellLine}\r')),
    );
    return SaveAndRunResult.success(command);
  }
}

/// Devuelve el intérprete adecuado según la extensión del archivo.
///
/// La lista es deliberadamente corta: solo se ofrece ejecutar lo que el corte
/// puede ejecutar de verdad. Las extensiones desconocidas devuelven `null`.
RunCommand? runCommandForPath(String path) {
  final extension = path.contains('.')
      ? path.substring(path.lastIndexOf('.')).toLowerCase()
      : '';
  final executable = switch (extension) {
    '.sh' || '.bash' => 'sh',
    '.py' => 'python3',
    '.js' || '.mjs' => 'node',
    '.dart' => 'dart',
    '.rb' => 'ruby',
    '.pl' => 'perl',
    _ => null,
  };
  if (executable == null) return null;
  return RunCommand(executable: executable, arguments: [path]);
}
