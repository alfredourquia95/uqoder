# Visión — IDE para Android con teclado y ratón

uqoder es un **IDE para Android** cuyo centro es una sesión de terminal real
(un PTY con proceso propio en Rust), no una colección de paneles alrededor de
un editor. La visión es que trabajar en una tablet con **teclado Bluetooth y
ratón** se sienta como trabajar en una laptop: atajos de teclado, menú
contextual con clic derecho, selección con ratón y foco predecible.

## Principios

1. **Una sesión real.** El proceso existe, recibe entrada, produce salida y
   se cierra sin recursos ocultos. Nada de backends simulados.
2. **Un recorrido completo.** Abrir proyecto → crear/editar archivo →
   guardar → ejecutar en el terminal, de principio a fin.
3. **Teclado y ratón primero.** Todo lo que se hace tocando también se puede
   hacer con teclado (atajos) o ratón (clic derecho, hover, arrastrar).
4. **Una sola verdad por responsabilidad.** Rust posee el PTY; Flutter posee
   el estado visual y los documentos.
5. **Capacidad visible solo cuando existe.** Sin botones decorativos ni
   placeholders.

## Flujo de uso típico (diagrama editable)

```mermaid
flowchart LR
    A[Abrir la app] --> B[Explorador del workspace]
    B --> C[Abrir archivo con doble clic o Ctrl+P]
    C --> D[Editar con teclado y ratón]
    D --> E[Guardar Ctrl+S]
    E --> F[Guardar y ejecutar Ctrl+R]
    F --> G[Resultado en el terminal del panel inferior]
    G --> B
```

## Qué es v0.1

v0.1 es la base estable: workbench responsive, terminal real con sesión
persistente, explorador, editor con resaltado, guardado atómico y ejecutar.
Se probó como APK en una tablet real (ver `vitacora.md`).

## Qué viene después

Ver `docs/roadmap.md`: correcciones reportadas desde la tablet, soporte de
ratón (menú contextual, hover), más atajos de teclado y mejoras de IDE.

## Límite explícito

No hay todavía rootfs embebido (proot/Alpine), LSP, Git ni depuración. Cada
uno será un recorrido completo con sus propias pruebas, como se describe en
`reglas.md`.
