# Vitácora de versiones

Cada entrega registra: versión, fecha, qué incluye, tag/commit, run de CI y
notas de prueba en dispositivo.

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
