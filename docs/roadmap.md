# Roadmap por recorridos

Cada versión es un recorrido completo con sus propias pruebas (ver
`reglas.md`). El estado de cada una se registra en `vitacora.md` y el trabajo
pendiente en `todo.md`.

## v0.1 — Base estable (entregada, etiquetada `v0.1.0`)

Workbench responsive, terminal real con sesión persistente, explorador,
editor con resaltado, guardado atómico, Guardar y ejecutar con verificación
del intérprete, APK arm64 en CI. Probada en tablet.

## v0.2 — Correcciones desde la tablet + ratón y teclado

- Correcciones reportadas tras probar el APK en la tablet (registradas en
  `todo.md` al llegar).
- Ratón: menú contextual con clic derecho (en editor, árbol y pestañas),
  hover, selección con arrastre.
- Teclado: ampliar atajos (Ctrl+S, Ctrl+P, Ctrl+R, cierre de pestaña,
  navegación entre paneles) y foco visible.
- Mantener la sesión del terminal viva en todos los cambios de vista.

## v0.3 — Edición de proyecto cómoda

- Buscar y reemplazar en el archivo abierto y en el workspace.
- Mejoras del árbol de archivos (arrastrar para renombrar/mover, menú
  contextual).
- Restaurar pestañas y documento activo al reabrir la app.

## v0.4 — Inteligencia útil

- Diagnósticos del intérprete en el panel inferior (parseo de errores con
  archivo/línea/posición y salto al editor).
- Autocompletado básico vía el intérprete existente, sin LSP todavía.

## Fuera de alcance por ahora

Rootfs embebido (proot/Alpine), LSP completo, Git integrado y depuración.
Cada uno será un recorrido completo con pruebas propias.
