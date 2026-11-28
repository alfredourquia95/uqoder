import '../entities/file_node.dart';

/// Contrato de acceso al workspace del usuario.
///
/// La implementación concreta usa `dart:io`, pero la aplicación no conoce esa
/// dependencia: solo pide listar, leer y escribir. Así el dominio y los casos
/// de uso se pueden probar con un adaptador en memoria.
abstract interface class WorkspacePort {
  /// Lista una carpeta y devuelve sus hijos directos ordenados.
  Future<List<FileNode>> list(String path);

  /// Lee un archivo de texto UTF-8. La implementación decide los límites.
  Future<String> readUtf8(String path);

  /// Escribe de forma atómica: temporal + rename, sin dejar restos.
  Future<void> writeAtomic(String path, String content);

  /// Crea un archivo vacío. Falla si ya existe.
  Future<void> createFile(String path);

  /// Crea una carpeta. Falla si ya existe.
  Future<void> createDir(String path);

  /// Indica si la ruta existe (archivo o carpeta).
  Future<bool> exists(String path);
}
