# Reglas del proyecto

Estas reglas son inquebrantables. Cualquier propuesta que las cambie se
debate primero en `todo.md` antes de tocar código.

## Plataforma

1. **Solo Android.** La única distribución es el APK (`applicationId`
   `dev.uqoder.app`). No se crean ni mantienen builds de Linux, Windows,
   macOS ni web: si aparece un archivo de otra plataforma, se elimina en el
   mismo commit que lo detecta.
2. El CI (`.github/workflows/android.yml`) es la referencia: `cargo fmt`,
   `clippy -D warnings`, `cargo test --workspace`, `flutter analyze`,
   `flutter test` y `flutter build apk` deben quedar en verde antes de
   etiquetar una versión. Usa cachés agresivos (SDK/NDK, `target/`, pub,
   Gradle) para que el build sea rápido.

## Código

3. Todo el texto visible para el usuario y todos los comentarios están en
   **castellano**.
4. Arquitectura hexagonal en `app/lib/`: `domain` (entidades + puertos),
   `application` (casos de uso + controladores), `infrastructure`
   (adaptadores), `presentation` (widgets puros + design system). Las reglas
   de dependencias las impone `app/test/architecture_test.dart`.
5. Los puertos (`TerminalPort`, `WorkspacePort`, ver `docs/puertos.md`) son
   contratos congelados: cambiarlos es una decisión de arquitectura anotada
   en `vitacora.md`.
6. Colores, fuentes y duraciones solo en `uqoder_tokens.dart`.
7. Sin placeholders visibles ni fallbacks simulados: si algo no existe, se
   dice con un mensaje real.
8. La ABI de `crates/` (tabla en `docs/arquitectura.md`) no cambia sin
   registrar el motivo en `vitacora.md`.

## Dinámica de trabajo

9. **Una pieza por commit**, cada commit con su prueba; los mensajes de
   commit en castellano y con prefijo (`feat:`, `fix:`, `docs:`, `refactor:`,
   `ci:`).
10. Las versiones siguen `v0.N` y cada entrega queda registrada en
    `vitacora.md` (qué incluye, commit/tag, run de CI y resultado) y etiquetada
    en git (`v0.1.0`, ...).
11. `todo.md` es el backlog vivo: lo que funciona queda marcado, lo pendiente
    tiene dueño y criterio de aceptación. Los diagramas de `docs/*.md` son
    mermaid editables: se modifican con el código, no se dejan atrás.
12. Antes de pasar correcciones nuevas, se parte siempre del último estado
    verde en GitHub (main + tag).
