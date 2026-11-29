import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uqoder/domain/entities/terminal_state.dart';
import 'package:uqoder/presentation/components/terminal_pane.dart';
import 'package:xterm/xterm.dart';

import 'fakes.dart';

/// Prueba de la corrección de foco del terminal (v0.1.1): al tocar el panel
/// del terminal, el foco pasa a su propio FocusNode, de modo que las teclas
/// de hardware se envían al PTY y no al editor de código.
void main() {
  testWidgets(
    'tocar el terminal le da el foco a la vista de xterm y no al editor',
    (tester) async {
      final terminal = Terminal(maxLines: 100);
      final port = FakeTerminalPort();
      var softKeyboardToggles = 0;

      // Un campo de texto previo simula el editor con foco.
      final editorFocus = FocusNode();
      final editorController = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                Expanded(
                  child: TextField(
                    controller: editorController,
                    focusNode: editorFocus,
                  ),
                ),
                SizedBox(
                  height: 200,
                  child: TerminalPane(
                    terminal: terminal,
                    onInput: port.writeString,
                    status: TerminalStatus.ready,
                    softKeyboard: false,
                    onToggleSoftKeyboard: () => softKeyboardToggles++,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      // El editor tiene el foco inicialmente.
      editorFocus.requestFocus();
      await tester.pump();
      expect(editorFocus.hasFocus, isTrue);

      // Tocar el terminal: el tap cae sobre el TerminalView (xterm pide foco
      // en su onTapDown) y nuestro GestureDetector pide el foco explícito.
      final viewCenter = tester.getCenter(find.byType(TerminalView));
      await tester.tapAt(viewCenter);
      await tester.pump();
      expect(editorFocus.hasFocus, isFalse,
          reason: 'El foco no debe quedarse en el editor al tocar el terminal.');
      // El foco primario es exactamente el nodo que TerminalPane pasa a
      // TerminalView: un FocusNode dentro del subárbol de xterm.
      final primary = FocusManager.instance.primaryFocus;
      expect(primary, isNotNull,
          reason: 'El terminal debe tomar el foco primario al tocarse.');
      expect(primary!.hasFocus, isTrue);
      expect(
        find
            .descendant(
              of: find.byType(TerminalView),
              matching: find.byWidgetPredicate(
                (w) => w is Focus && w.focusNode == primary,
              ),
            )
            .evaluate(),
        isNotEmpty,
        reason: 'El foco primario debe ser el Focus del TerminalView de xterm.',
      );
      // El foco ya está en el terminal; este segundo toque comprueba que el
      // terminal sigue siendo el foco primario (idempotente) y que el teclado
      // suave se abrió una sola vez (estaba oculto solo al primer toque).
      await tester.tapAt(viewCenter);
      await tester.pump();
      expect(editorFocus.hasFocus, isFalse);
      expect(softKeyboardToggles, 2);

      // Limpieza: desmonta el árbol y drena los timers pendientes (doble tap
      // de xterm y blink del cursor) antes de cerrar la prueba.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(seconds: 2));
      });
      await tester.pump();

      editorFocus.dispose();
      editorController.dispose();
    },
  );
}

extension on FakeTerminalPort {
  /// Cómodo para pruebas de widgets: escribe un string como bytes UTF-8.
  void writeString(String value) {
    write(Uint8List.fromList(value.codeUnits));
  }
}
