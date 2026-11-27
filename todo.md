# uqoder — control de iteraciones

Este archivo sustituye el plan anterior. El producto se reordena alrededor de una sesión Linux real; no se mantiene compatibilidad con el antiguo modelo de documentos FFI.

## Corte actual: v0.1 — sesión y proyecto

- [x] Replantear producto, UX, arquitectura y documentación desde cero.
- [x] Sustituir `uqoder-core` por `uqoder-runtime` con PTY real.
- [x] Reescribir `uqoder-ffi`: sesiones opacas, E/S, resize, estado y cierre.
- [x] Implementar terminal móvil con `xterm.dart` y UTF-8 incremental.
- [x] Implementar workspace, documentos, guardado atómico y confirmación de descarte.
- [x] Conectar Guardar → Ejecutar con la sesión activa.
- [x] Añadir pruebas unitarias, integración Dart↔Rust y widgets móvil/escritorio.
- [x] Empaquetar la biblioteca en Android y Linux; CI ejecuta pruebas antes del APK.
- [x] Eliminar fallback nativo opcional, placeholders y rutas personales del toolchain.

## Verificación y límites del corte

Consulta `docs/03-delivery/verification.md` para comandos y resultados exactos.

- [ ] Probar el APK en un dispositivo Android arm64 físico.
- [ ] Probar una sesión interactiva prolongada (editor de terminal, señales y scrollback) en dispositivo.
- [ ] Instalar Alpine/proot: no está incluido ni se anuncia como disponible.
- [ ] LSP, Git, highlighting y restauración de sesión: no forman parte de este corte.

## Siguiente recorrido: v0.2 — Linux embebido

1. Descargar y verificar rootfs Alpine arm64 con reanudación/recuperación.
2. Empaquetar `proot` y configurar el launcher desde el producto.
3. Definir VFS/home persistente entre Android y Alpine.
4. Aceptar solo cuando instalar un paquete, reiniciar y ejecutar un proyecto funcione en dispositivo real.
