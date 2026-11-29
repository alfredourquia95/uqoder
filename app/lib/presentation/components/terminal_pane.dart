import 'package:material_ui/material_ui.dart';
import 'package:xterm/xterm.dart';

import '../../domain/entities/terminal_state.dart';
import '../design_system/uqoder_theme.dart';
import '../design_system/uqoder_tokens.dart';

/// Vista del terminal basada en `TerminalView` de xterm.
///
/// La sesión (proceso + PTY) vive en el [Terminal] que recibe este widget, así
/// que cambiar de vista o de pestaña NO la recrea: el mismo [Terminal] se
/// vuelve a pintar en el nuevo árbol de widgets.
///
/// Fix del caret fantasma del IME: el `TerminalView` se usa con
/// `hardwareKeyboardOnly`, de modo que xterm nunca abre una conexión de texto
/// con el IME y nunca envía `setCaretRect` (esa era la causa del caret
/// duplicado). El teclado suave se atiende con un campo de texto oculto y
/// transparente (1×1, cursor transparente) cuyo contenido se traduce a bytes
/// del terminal mediante [onInput].
class TerminalPane extends StatefulWidget {
  const TerminalPane({
    required this.terminal,
    required this.onInput,
    this.status = TerminalStatus.ready,
    this.error,
    this.softKeyboard = false,
    this.onToggleSoftKeyboard,
    super.key,
  });

  /// Parser del terminal. Pertenece a la capa de aplicación; aquí solo se pinta.
  final Terminal terminal;

  /// Recibe el texto tecleado en el teclado suave o en la fila de teclas extra.
  final ValueChanged<String> onInput;

  /// Estado actual de la sesión, para mostrar avisos de error o salida.
  final TerminalStatus status;

  /// Diagnóstico cuando [status] es [TerminalStatus.error].
  final String? error;

  /// Si el teclado suave está visible (el campo oculto tiene el foco).
  final bool softKeyboard;

  /// Alterna la visibilidad del teclado suave.
  final VoidCallback? onToggleSoftKeyboard;

  @override
  State<TerminalPane> createState() => _TerminalPaneState();
}

class _TerminalPaneState extends State<TerminalPane> {
  /// Controlador del campo oculto. Guarda el último texto confirmado por el
  /// IME para detectar inserciones y borrados comparing valores.
  final TextEditingController _hiddenController = TextEditingController();
  final FocusNode _hiddenFocus = FocusNode();
  String _lastHiddenValue = '';

  /// Foco propio del terminal: al tocar la vista se pide explícitamente, así
  /// el foco nunca queda en el editor (las teclas de hardware van al PTY, no
  /// al documento abierto).
  final FocusNode _terminalFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _hiddenController.addListener(_bridgeIme);
  }

  @override
  void didUpdateWidget(covariant TerminalPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Al mostrar el teclado suave se enfoca el campo oculto; al ocultarlo se
    // devuelve el foco al terminal para que las teclas de hardware sigan yendo
    // al `TerminalView`.
    if (widget.softKeyboard && !oldWidget.softKeyboard) {
      _hiddenFocus.requestFocus();
    } else if (!widget.softKeyboard && oldWidget.softKeyboard) {
      // Al cerrar el teclado suave el foco vuelve al terminal, no al editor.
      _hiddenFocus.unfocus();
      _terminalFocus.requestFocus();
    }
  }

  /// Traduce los cambios del IME a bytes del terminal.
  ///
  /// Si el texto crece, se envía el fragmento insertado; si mengua, se envían
  /// tantos retrocesos (`\x7f`) como caracteres eliminados. Así el teclado
  /// suave puede escribir y borrar igual que uno físico.
  void _bridgeIme() {
    final value = _hiddenController.text;
    final previous = _lastHiddenValue;
    if (value == previous) return;
    if (value.length > previous.length &&
        value.startsWith(previous)) {
      widget.onInput(value.substring(previous.length));
    } else if (value.length < previous.length &&
        previous.startsWith(value)) {
      widget.onInput('\x7f' * (previous.length - value.length));
    } else {
      // Composición intermedia del IME: se confirma lo nuevo y se borra lo
      // anterior para no acumular texto fantasma.
      if (previous.isNotEmpty) widget.onInput('\x7f' * previous.length);
      if (value.isNotEmpty) widget.onInput(value);
    }
    _lastHiddenValue = value;
    // El campo siempre vuelve a quedar vacío: es solo un puente hacia el PTY.
    if (value.isNotEmpty) {
      _hiddenController.clear();
      _lastHiddenValue = '';
    }
  }

  @override
  void dispose() {
    _hiddenController.removeListener(_bridgeIme);
    _hiddenController.dispose();
    _hiddenFocus.dispose();
    _terminalFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.status;
    return Stack(
      children: [
        Listener(
          // Al pulsar sobre el terminal se enfoca su FocusNode (las teclas
          // de hardware van al PTY) y, si el teclado suave está oculto, se
          // abre. Listener actúa en la bajada del puntero, antes que los
          // gestos internos de xterm.
          onPointerDown: (_) {
            _terminalFocus.requestFocus();
            if (!widget.softKeyboard) widget.onToggleSoftKeyboard?.call();
          },
          child: TerminalView(
            widget.terminal,
            // Sin conexión IME propia: evita el caret fantasma. Las teclas de
            // hardware siguen funcionando mediante CustomKeyboardListener.
            hardwareKeyboardOnly: true,
            focusNode: _terminalFocus,
            theme: UqoderTheme.terminal,
            textStyle: TerminalStyle.fromTextStyle(
              UqoderType.code.copyWith(color: UqoderColors.text),
            ),
            backgroundOpacity: 1,
            cursorType: TerminalCursorType.block,
            alwaysShowCursor: true,
            padding: const EdgeInsets.all(UqoderSpace.x2),
          ),
        ),
        if (status == TerminalStatus.error)
          Positioned(
            left: UqoderSpace.x2,
            right: UqoderSpace.x2,
            bottom: UqoderSpace.x2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: UqoderColors.bg1,
                border: Border.all(color: UqoderColors.error),
                borderRadius: BorderRadius.circular(UqoderRadius.control),
              ),
              child: Padding(
                padding: const EdgeInsets.all(UqoderSpace.x2),
                child: Text(
                  widget.error ?? 'Error desconocido del terminal.',
                  style: UqoderType.uiSmall.copyWith(color: UqoderColors.error),
                ),
              ),
            ),
          )
        else if (status == TerminalStatus.exited)
          Positioned(
            right: UqoderSpace.x2,
            bottom: UqoderSpace.x2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: UqoderColors.bg1,
                border: Border.all(color: UqoderColors.border),
                borderRadius: BorderRadius.circular(UqoderRadius.control),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: UqoderSpace.x2,
                  vertical: UqoderSpace.x1,
                ),
                child: Text(
                  'Proceso terminado',
                  style: UqoderType.uiSmall.copyWith(color: UqoderColors.muted),
                ),
              ),
            ),
          ),
        // Campo oculto que recibe el teclado suave. Es de 1×1 píxel y fully
        // transparente, con el cursor invisible: así el IME escribe aquí sin
        // dejar ningún caret visible sobre el terminal.
        Positioned(
          right: 0,
          bottom: 0,
          child: Opacity(
            opacity: 0,
            child: SizedBox(
              width: 1,
              height: 1,
              child: TextField(
                controller: _hiddenController,
                focusNode: _hiddenFocus,
                cursorColor: UqoderColors.transparent,
                cursorWidth: 0,
                cursorHeight: 1,
                style: UqoderType.uiSmall.copyWith(
                  color: UqoderColors.transparent,
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.send,
                onSubmitted: (value) {
                  if (value.isNotEmpty) widget.onInput(value);
                  widget.onInput('\r');
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
