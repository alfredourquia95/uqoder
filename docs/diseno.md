# Diseño del workbench

Todo el diseño visual sale de un único archivo de tokens:
`app/lib/presentation/design_system/uqoder_tokens.dart`. Está prohibido por
test (`app/test/architecture_test.dart`) usar colores, fuentes o duraciones
hardcodeados fuera de él.

## Tokens (v0.1)

| Token | Valor |
| --- | --- |
| `bg0` / `bg1` / `bg2` | `#141414` / `#1B1B1B` / `#1F1F1F` |
| `border` | `#2A2A2A` |
| `text` / `muted` | `#D4D4D4` / `#8A8A8A` |
| `accent` / `error` / `warn` / `ok` | `#3DDC97` / `#F44747` / `#CCA700` / `#89D185` |
| Editor | JetBrains Mono 13.5, interlineado 1.5 |
| UI | Inter 13 |
| Espaciado | 4 / 8 / 12 / 16 |
| Radios | 4 / 6 |
| Motion | 120 / 180 / 240 ms, `easeOutCubic` |
| Parpadeo del cursor | 530 ms |
| Breakpoints | 840 dp (completo) / 600 dp (compacto) |

Las fuentes (OFL) viven en `app/fonts/`.

## Layout (diagrama editable)

```mermaid
flowchart TB
    subgraph WorkbenchShell
        AB[ActivityBar] --- SB[SideBar: FileTree]
        AB --- MAIN
        subgraph MAIN
            ET[EditorTabs] --> BC[Breadcrumbs] --> EP[EditorPane: code_forge]
            EP --> BP[BottomPanel: TerminalPane + ExtraKeysRow]
        end
        MAIN --- SB
        WorkbenchShell --- ST[StatusBar]
        WorkbenchShell --- CP[CommandPalette: Ctrl+P]
    end
```

Comportamiento responsive (ver `app/test/workbench_layout_test.dart`):

- **≥ 840 dp**: layout completo con sidebar fijo.
- **600–840 dp**: el sidebar pasa a overlay sobre el contenido.
- **< 600 dp**: navegación inferior y un solo panel visible.

## Interacción con teclado y ratón

- `Ctrl+P`: paleta de comandos (también botón central del header).
- `Ctrl+S`: guardar; **Guardar y ejecutar** verifica el intérprete antes de
  enviar el comando al terminal.
- El terminal usa teclado físico directo (`hardwareKeyboardOnly`) más un
  campo oculto para el teclado suave; no hay caret fantasma del IME.
- ExtraKeysRow: `esc`, `tab`, `⌫`, `⏎`, flechas, `|`, `~`, `/`, `ctrl+c` y
  toggle del teclado suave.
