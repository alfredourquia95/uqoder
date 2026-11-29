import 'package:material_ui/material_ui.dart';

import '../design_system/uqoder_tokens.dart';

/// Fila de teclas especiales que se muestra sobre el teclado suave.
///
/// Cada tecla emite su texto o secuencia ANSI correspondiente mediante
/// [onKey]; la fila no sabe qué terminal lo consume. Incluye las teclas que un
/// teclado móvil no tiene: Esc, Tab, Enter, retroceso, flechas, Ctrl+C, `|`,
/// `~` y `/`.
class ExtraKeysRow extends StatelessWidget {
  const ExtraKeysRow({required this.onKey, this.onToggleKeyboard, super.key});

  /// Recibe el texto o secuencia que representa la tecla pulsada.
  final ValueChanged<String> onKey;

  /// Alterna el teclado suave (tecla ⌨). Puede ser nulo si no aplica.
  final VoidCallback? onToggleKeyboard;

  /// Secuencias ANSI que envía cada tecla especial.
  static const _escape = '\x1b';
  static const _ctrlC = '\x03';
  static const _tab = '\t';
  static const _backspace = '\x7f';
  static const _enter = '\r';

  @override
  Widget build(BuildContext context) {
    final keys = <({String label, String value})>[
      (label: 'esc', value: _escape),
      (label: 'tab', value: _tab),
      (label: '⌫', value: _backspace),
      (label: '⏎', value: _enter),
      (label: '←', value: '$_escape[D'),
      (label: '↑', value: '$_escape[A'),
      (label: '↓', value: '$_escape[B'),
      (label: '→', value: '$_escape[C'),
      (label: '|', value: '|'),
      (label: '~', value: '~'),
      (label: '/', value: '/'),
      (label: 'ctrl+c', value: _ctrlC),
    ];

    return Container(
      height: UqoderSizes.extraKeysCompact,
      color: UqoderColors.bg1,
      padding: const EdgeInsets.symmetric(horizontal: UqoderSpace.x1),
      child: Row(
        children: [
          if (onToggleKeyboard != null)
            _KeyChip(label: '⌨', onTap: onToggleKeyboard!),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: keys.length,
              separatorBuilder: (_, _) => const SizedBox(width: UqoderSpace.x1),
              itemBuilder: (context, index) {
                final key = keys[index];
                return _KeyChip(
                  label: key.label,
                  onTap: () => onKey(key.value),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

final class _KeyChip extends StatelessWidget {
  const _KeyChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  /// Alto del chip de cada tecla (30 px de fila compacta menos padding).
  static const _chipHeight = 22.0;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(UqoderRadius.control),
      child: Container(
        height: _chipHeight,
        constraints: const BoxConstraints(minWidth: 34),
        padding: const EdgeInsets.symmetric(horizontal: UqoderSpace.x2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: UqoderColors.bg2,
          border: Border.all(color: UqoderColors.border),
          borderRadius: BorderRadius.circular(UqoderRadius.control),
        ),
        child: Text(
          label,
          style: UqoderType.codeSmall.copyWith(color: UqoderColors.text),
        ),
      ),
    );
  }
}
