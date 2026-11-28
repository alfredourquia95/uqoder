/// Acción que puede ejecutarse desde la paleta de comandos.
///
/// El dominio solo guarda datos; la asociación con una función concreta se
/// resuelve en la capa de aplicación mediante [id]. Así la paleta no necesita
/// importar controladores ni ejecutar lógica de negocio.
final class Command {
  const Command({
    required this.id,
    required this.title,
    this.subtitle,
    this.shortcut,
    this.keywords = const [],
  });

  /// Identificador estable que usa el workbench para despachar la acción.
  final String id;

  /// Texto principal que ve el usuario.
  final String title;

  /// Texto secundario opcional, por ejemplo el atajo o una descripción.
  final String? subtitle;

  /// Atajo de teclado mostrado a la derecha.
  final String? shortcut;

  /// Palabras adicionales que participan en la búsqueda difusa.
  final List<String> keywords;
}

/// Comando de ejecución asociado a un archivo del workspace.
///
/// Separa el ejecutable de los argumentos para poder verificar con `which`
/// antes de enviar nada al terminal.
final class RunCommand {
  const RunCommand({
    required this.executable,
    required this.arguments,
  });

  /// Intérprete que debe existir en el PATH, por ejemplo `python3`.
  final String executable;

  /// Argumentos que se pasan al intérprete, incluida la ruta del archivo.
  final List<String> arguments;

  /// Línea de shell que se escribe en el terminal.
  String get shellLine =>
      [executable, ...arguments.map(shellQuote)].join(' ');
}

/// Cita un valor para que el shell lo trate como un único argumento.
///
/// Se usa tanto para las rutas de los archivos como para las variables de
/// entorno del PTY. No evalúa el contenido.
String shellQuote(String value) => "'${value.replaceAll("'", "'\\''")}'";
