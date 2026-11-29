# Arquitectura

Arquitectura hexagonal: las dependencias apuntan hacia dentro y solo
`app/lib/main.dart` inyecta los adaptadores concretos.

```mermaid
flowchart TB
    subgraph app["app/lib"]
        P["presentation<br/>widgets puros + design_system + screens"] --> A
        A["application<br/>casos de uso + controladores"] --> D
        I["infrastructure<br/>FfiTerminalAdapter (dart:ffi)<br/>IoWorkspaceAdapter (dart:io)"] -. implementa .-> D
        D["domain<br/>entidades + puertos"]
    end
    I --> FFI["uqoder-ffi<br/>ABI C, panic-safe"]
    FFI --> RT["uqoder-runtime<br/>portable-pty, hilos de E/S"]
```

Reglas (verificadas en CI por `app/test/architecture_test.dart`):

- `presentation` solo importa `domain` + `application` (+ paquetes de UI).
  Nunca `dart:ffi`, `dart:io` ni `infrastructure`.
- `application` solo importa `domain` y paquetes explícitos
  (`flutter/foundation`, `xterm`, `path`).
- `infrastructure` implementa los puertos; no conoce `application` ni
  `presentation`.
- Colores, fuentes y duraciones solo en
  `presentation/design_system/uqoder_tokens.dart`.

## Flujo del terminal (diagrama editable)

```mermaid
sequenceDiagram
    participant UI as TerminalPane (presentation)
    participant TC as TerminalController (application)
    participant FFI as uqoder-ffi (ABI C)
    participant RT as uqoder-runtime (PTY)
    UI->>TC: tecleo / resize
    TC->>FFI: uqoder_session_write / resize(rows, cols)
    FFI->>RT: escribe en el PTY / cambia tamaño
    RT-->>FFI: cola ACOTADA (256 eventos) con backpressure
    FFI-->>TC: uqoder_session_read (no bloqueante)
    TC-->>UI: bytes → xterm → pantalla
```

La cola del hilo lector es acotada: si la app no lee, el `send` se bloquea y
el proceso hijo recibe backpressure por el búfer del PTY (probado con
`yes | head -n 100000` en `crates/uqoder-runtime/tests/pty.rs`).

## ABI (sin cambios desde v0.1)

| Símbolo | Contrato |
| --- | --- |
| `uqoder_session_open` | cwd UTF-8 obligatorio; comando opcional; handle o null + diagnóstico |
| `uqoder_session_write` | encola bytes de entrada |
| `uqoder_session_read` | bytes disponibles, 0 o estado negativo |
| `uqoder_session_resize` | recibe rows, cols como `u16` |
| `uqoder_session_is_alive` | 1 vivo, 0 terminado, negativo error |
| `uqoder_session_close` | idempotente, no libera el handle |
| `uqoder_session_free` | cierra y libera; acepta null |

Estados: `0` OK; `-1` puntero nulo; `-2` UTF-8 inválido; `-3` argumento
inválido; `-4` E/S; `-5` cerrado; `-6` panic contenido.

## Entorno del proceso al abrir la sesión

`FfiTerminalAdapter` envuelve el comando con `env` para fijar
`TERM=xterm-256color`, `HOME` y `TMPDIR` de la app, `PS1='${PWD##*/} $ '` y
`LANG=C.UTF-8`, sin cambiar la ABI de `crates/`.

## Solo Android

La app solo se distribuye como **APK** (`applicationId` `dev.uqoder.app`).
No existen builds de Linux, Windows, macOS ni web: `app/` solo contiene
`android/`, `lib/`, `test/`, `fonts/` y configuración.
