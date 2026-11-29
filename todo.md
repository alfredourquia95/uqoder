# uqoder — TODO (backlog vivo)

Reglas de este archivo en `reglas.md`. Lo que ya funciona está registrado en
`vitacora.md` (v0.1.0). Las tareas pendientes llevan dueño y criterio de
aceptación.

## Base actual

- **v0.1.1 entregada** (tag `v0.1.1`): paquete de correcciones UI/UX —
  toggles reales en la activity bar, foco del terminal, fila de teclas extra
  compacta solo en layout estrecho, scrollbar sin franja gris, separadores
  de paneles en verde acento y barra macOS sobre el terminal. Ver
  `vitacora.md`.
- Plataforma única: **Android / APK** (`dev.uqoder.app`). Nada de Linux,
  Windows ni web.
- Visión: IDE para Android pensado para **teclado y ratón**, experiencia tipo
  laptop (`docs/vision.md`).

## v0.2 — Ratón/teclado avanzado (en curso)

- [x] ~~Aplicar las correcciones que el owner prepara tras probar el APK en la
  tablet~~ → entregadas como **v0.1.1** (ver `vitacora.md`).
- [ ] Menú contextual con clic derecho en editor, árbol de archivos y pestañas
      (renombrar, cerrar, guardar, ejecutar).
      *Criterio*: `onSecondaryTapUp` en los widgets puros; test de widget que
      abre el menú y ejecuta una acción.
- [ ] Ampliar atajos de teclado: Ctrl+S guardar, Ctrl+R guardar y ejecutar,
      Ctrl+W cerrar pestaña (con aviso si está sucia), Ctrl+Tab cambiar de
      pestaña, foco visible.
      *Criterio*: `Shortcuts`/`Actions` en `workbench_screen.dart`; test con
      `tester.sendKeyEvent`.
- [ ] Selección con ratón en el editor y doble clic para seleccionar palabra
      (delegar en `code_forge`).
      *Criterio*: test de widget con eventos de pointer.
- [ ] Mantener viva la sesión del terminal al navegar (ya cubierto por
      `terminal_session_survival_test.dart`; vigilar que no rompa con los
      cambios de v0.2).

## v0.3 — Edición de proyecto cómoda

- [ ] Buscar y reemplazar en el archivo abierto y en todo el workspace.
- [ ] Árbol de archivos: renombrar/mover con arrastrar y menú contextual.
- [ ] Restaurar pestañas abiertas y documento activo al reiniciar la app.

## v0.4 — Inteligencia útil

- [ ] Diagnósticos del intérprete en el panel inferior con salto a
      archivo/línea/columna en el editor.
- [ ] Autocompletado básico vía el intérprete existente.

## Fuera de alcance por ahora

Rootfs embebido (proot/Alpine), LSP completo, Git integrado, depuración.
Cada uno será un recorrido completo con pruebas propias (`docs/roadmap.md`).
