# Roadmap orientado a recorridos

## v0.1 — Sesión y proyecto (reescritura actual)

PTY real, terminal móvil, workspace, edición/guardado y ejecución en la misma sesión. Integración Rust↔Dart, empaquetado Android/Linux y pruebas del recorrido.

## v0.2 — Linux embebido de verdad

- Instalador de Alpine arm64 con descarga verificable, checksum y recuperación de instalaciones incompletas.
- Binarios `proot` empaquetados y launcher configurado por el producto, no por variables de desarrollo.
- VFS explícita entre workspace Android y rootfs; home persistente y permisos probados.
- Instalar paquetes, reiniciar la app y ejecutar un proyecto dentro de Alpine como prueba de aceptación.

## v0.3 — Inteligencia de lenguaje útil

- Cliente LSP con lifecycle, cancelación y negociación de posiciones; UTF-16 por defecto, UTF-8 solo si ambos extremos lo negocian.
- Diagnósticos, completion y go-to-definition conectados al documento y al workspace embebido.
- rust-analyzer como primer servidor, dentro del runtime donde están sus fuentes y toolchain.

## v0.4 — Proyecto diario

- Restauración de workspace/documentos y gestión segura de cambios externos.
- Highlighting incremental, búsqueda y operaciones de archivos adicionales.
- Git con estados y errores visibles; sin comandos ocultos.

## Después

Extensiones aisladas, SSH, debug adapters y más plataformas se evaluarán después de que los recorridos anteriores sean fiables en un dispositivo real.
