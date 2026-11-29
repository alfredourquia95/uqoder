# Vitácora de versiones

Cada entrega registra: versión, fecha, qué incluye, tag/commit, run de CI y
notas de prueba en dispositivo.

## v0.1.1 — 2026-11-29 — Paquete de correcciones UI/UX

- **Tag**: `v0.1.1` sobre `main` (commit `e887f68`).
- **Incluye** (una pieza por commit, cada una con su prueba):
  - Tokens nuevos en `uqoder_tokens.dart`: `panelDivider` (verde acento
    atenuado), semáforo macOS (`macClose`/`macMinimize`/`macMaximize`),
    `terminalChrome` (32 px), `trafficLight` (12 px), `extraKeysCompact`
    (30 px) y `scrollbarThickness` (6 px).
  - `selectSection` con **toggles reales** en layout ancho: «Archivos»
    muestra/oculta la barra lateral y «Terminal» muestra/oculta el panel
    inferior (`workbench_controller.dart`).
  - Foco corregido del terminal: `TerminalPane` usa su propio `FocusNode` y
    lo pide al pulsar, así las teclas de hardware van al PTY y no al editor.
  - Fila de teclas extra compacta (30 px) y **solo en layout estrecho**.
  - Scrollbar del editor sin track gris sobre el texto: thumb fino de 6 px
    semitransparente y sin indicador de línea.
  - Separadores de paneles en verde acento (`PanelDivider`) entre activity
    bar, lateral, contenido y barra de estado; splitters en verde acento.
  - Barra estilo **macOS** sobre el terminal: semáforo
    cerrar/minimizar/maximizar, título con la pestaña activa
    (`mac_terminal_chrome.dart`).
- **Verificación**: `cargo fmt --check` OK; `cargo clippy -D warnings` OK;
  `cargo test --workspace` OK salvo flake ambiental preexistente en
  `bounded_queue_completes_yes_pipe_head_pipeline` (falla igual en v0.1.0;
  `yes | head` no termina en este entorno). `flutter analyze` sin issues;
  `flutter test` 80/80 (golden 1200 dp regenerado).

## v0.1.0 — 2026-11-29 — Base estable del IDE Android

- **Tag**: `v0.1.0` sobre `main`.
- **Incluye**:
  - Arquitectura hexagonal en `app/lib/` (domain / application /
    infrastructure / presentation) con puertos congelados `TerminalPort` y
    `WorkspacePort` (`docs/puertos.md`).
  - Workbench estilo VS Code responsive (≥840 dp completo, 600–840 overlay,
    <600 navegación inferior): activity bar, sidebar con árbol, pestañas con
    `code_forge`, breadcrumbs, panel inferior con terminal, fila de teclas
    extra, barra de estado y paleta de comandos (Ctrl+P).
  - Terminal real: PTY en Rust vía ABI FFI, sesión persistente al cambiar de
    vista/pestaña/panel, entorno del proceso fijado (`TERM=xterm-256color`,
    `HOME`, `PS1`, `LANG=C.UTF-8`, `TMPDIR`), cola del lector acotada (256
    eventos) con backpressure.
  - Editor: guardado atómico, dedupe de pestañas, aviso de descarte, **Guardar
    y ejecutar** con verificación del intérprete (`which` + PATH).
  - Solo Android: `applicationId` `dev.uqoder.app`; sin builds de otras
    plataformas.
  - Diseño centralizado en `uqoder_tokens.dart`; fuentes OFL en `app/fonts/`.
  - Test de arquitectura en CI (reglas de capas + tokens).
- **Verificación**: `cargo fmt/clippy/test` OK; `flutter analyze` sin issues;
  `flutter test` 68/68 (incluye golden 1200 dp, layouts 600–1200 dp,
  supervivencia de la sesión y PTY real).
- **CI**: run 46198924198 en `main` — `verify-and-build` **success** (APK
  arm64 como artifact `uqoder-debug-arm64`).
- **Prueba en dispositivo**: APK instalado y revisado en tablet por el owner
  el 2026-11-29; correcciones pendientes pasan a `todo.md` (v0.2).
- **Cachés de CI**: SDK/NDK, `target/` de Rust, pub-cache/.dart_tool y Gradle
  con claves por hash y `restore-keys` (ver `docs/verificacion.md`).
