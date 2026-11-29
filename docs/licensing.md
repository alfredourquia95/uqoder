# Licencias y procedencia

La reescritura no copia código de j-code-android ni conserva el modelo de documentos anterior. El código del proyecto se distribuye bajo MIT; consulta `LICENSE`.

Dependencias principales:

- `portable-pty` (MIT): PTY y proceso.
- `shell-words` (MIT/Apache-2.0, según manifiesto upstream): división de argumentos.
- `xterm.dart` (MIT): emulación y vista de terminal.
- Flutter, `ffi`, `path`, `path_provider` y `material_ui`: sus licencias upstream incluidas por sus distribuciones.

El archivo `Cargo.lock` y `app/pubspec.lock` fijan versiones transitivas. Antes de una distribución pública debe generarse el inventario de avisos de licencia de esas versiones exactas y verificar los artefactos de cualquier futuro rootfs/proot por separado.
