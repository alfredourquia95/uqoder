# Visión de producto

## Qué es uqoder

Un IDE móvil cuyo centro es una computadora de desarrollo real, no una colección de paneles alrededor de un editor. La sesión de terminal es persistente y comparte el workspace con los archivos que se editan.

## Orden del producto

1. **Una sesión real.** El proceso existe, recibe entrada, produce salida y puede cerrarse sin recursos ocultos.
2. **Un recorrido completo.** Crear/abrir, editar, guardar y ejecutar debe funcionar de principio a fin en una pantalla táctil.
3. **Una sola verdad por responsabilidad.** Rust posee el PTY; Flutter posee el estado visual y los documentos. No se duplican motores ni se degrada silenciosamente a simulaciones.
4. **Capacidad visible solo cuando existe.** No hay botones decorativos para LSP, Git, distribuciones Linux o depuración.
5. **Móvil primero, adaptable después.** Las tres áreas principales conservan estado al cambiar de sección; pantallas anchas usan navegación lateral.

## Criterios de aceptación del primer corte

- Abrir `/bin/sh` en un PTY y comprobar su cwd mediante una prueba que atraviese Dart y Rust.
- Escribir y redimensionar el terminal, interpretar ANSI y conservar UTF-8 aunque un carácter llegue dividido entre lecturas.
- Crear carpetas y archivos, impedir traversal por nombre y no seguir symlinks fuera del workspace.
- Abrir texto UTF-8 de hasta 4 MiB, editarlo sin dobles notificaciones y guardarlo mediante rename atómico.
- Confirmar antes de cerrar cambios sin guardar.
- Ejecutar un archivo guardado en la misma sesión visible.
- Presentar errores nativos reales, sin fallback que aparente una sesión funcional.
- Verificar un layout móvil y uno ancho sin overflow.

## Límite explícito

Este corte no incluye todavía un rootfs Alpine/Debian, LSP, Git, highlighting, extensiones ni depuración. Android usa `/system/bin/sh`; una distribución embebida requiere empaquetado de `proot`, rootfs y correspondencia de rutas, y se tratará como otro recorrido completo.
