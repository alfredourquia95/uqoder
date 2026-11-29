import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/command.dart';
import '../design_system/uqoder_tokens.dart';

/// Paleta de comandos con búsqueda difusa y animación fade+scale de 150 ms.
///
/// Es pura: recibe la lista de [Command] y emite [onExecute] con el id del
/// comando elegido. La búsqueda es una subsecuencia insensible a
/// mayúsculas: cada carácter del filtro debe aparecer, en orden, en el título
/// o en las palabras clave.
class CommandPalette extends StatefulWidget {
  const CommandPalette({
    required this.commands,
    required this.onExecute,
    required this.onDismiss,
    super.key,
  });

  final List<Command> commands;
  final ValueChanged<String> onExecute;
  final VoidCallback onDismiss;

  @override
  State<CommandPalette> createState() => _CommandPaletteState();
}

class _CommandPaletteState extends State<CommandPalette>
    with SingleTickerProviderStateMixin {
  final TextEditingController _filterController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  late final AnimationController _animation;
  int _highlighted = 0;
  String _filter = '';

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(
      vsync: this,
      duration: UqoderMotion.palette,
    )..forward();
    _filterController.addListener(() {
      setState(() {
        _filter = _filterController.text;
        _highlighted = 0;
      });
    });
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _focusNode.requestFocus(),
    );
  }

  @override
  void dispose() {
    _animation.dispose();
    _filterController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Filtra los comandos con coincidencia difusa y los ordena por posición
  /// de la primera coincidencia (las coincidencias tempranas van primero).
  List<Command> get _matches {
    final query = _filter.trim().toLowerCase();
    if (query.isEmpty) return widget.commands;
    final scored = <({Command command, int score})>[];
    for (final command in widget.commands) {
      final haystack = '${command.title} ${command.keywords.join(' ')}'
          .toLowerCase();
      var index = 0;
      var found = true;
      for (final char in query.characters) {
        index = haystack.indexOf(char, index);
        if (index < 0) {
          found = false;
          break;
        }
        index++;
      }
      if (found) scored.add((command: command, score: index));
    }
    scored.sort((a, b) => a.score.compareTo(b.score));
    return [for (final item in scored) item.command];
  }

  void _execute(Command command) {
    widget.onExecute(command.id);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final matches = _matches;
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      if (matches.isNotEmpty) {
        setState(() => _highlighted = (_highlighted + 1) % matches.length);
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      if (matches.isNotEmpty) {
        setState(
          () => _highlighted =
              (_highlighted - 1 + matches.length) % matches.length,
        );
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      if (matches.isNotEmpty) {
        _execute(matches[_highlighted.clamp(0, matches.length - 1)]);
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onDismiss();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matches;
    return GestureDetector(
      onTap: widget.onDismiss,
      child: ColoredBox(
        color: UqoderColors.scrim,
        child: Center(
          child: FadeTransition(
            opacity: _animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1).animate(
                CurvedAnimation(parent: _animation, curve: UqoderMotion.curve),
              ),
              child: GestureDetector(
                onTap: () {},
                child: Container(
                  width: 480,
                  constraints: const BoxConstraints(maxHeight: 380),
                  decoration: BoxDecoration(
                    color: UqoderColors.bg1,
                    border: Border.all(color: UqoderColors.border),
                    borderRadius: BorderRadius.circular(UqoderRadius.popup),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(UqoderSpace.x2),
                        child: Focus(
                          focusNode: _focusNode,
                          onKeyEvent: _onKey,
                          child: TextField(
                            controller: _filterController,
                            decoration: const InputDecoration(
                              hintText: 'Escribe un comando…',
                              prefixIcon: Icon(Icons.search),
                              isDense: true,
                            ),
                            style: UqoderType.ui.copyWith(
                              color: UqoderColors.text,
                            ),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      Flexible(
                        child: matches.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(UqoderSpace.x4),
                                child: Text(
                                  'Sin resultados',
                                  style: UqoderType.ui.copyWith(
                                    color: UqoderColors.muted,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                itemCount: matches.length,
                                itemBuilder: (context, index) {
                                  final command = matches[index];
                                  final highlighted = index == _highlighted;
                                  return InkWell(
                                    onTap: () => _execute(command),
                                    onHover: (_) =>
                                        setState(() => _highlighted = index),
                                    child: Container(
                                      color: highlighted
                                          ? UqoderColors.selection
                                          : UqoderColors.transparent,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: UqoderSpace.x3,
                                        vertical: UqoderSpace.x2,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  command.title,
                                                  style: UqoderType.ui.copyWith(
                                                    color: UqoderColors.text,
                                                  ),
                                                ),
                                                if (command.subtitle != null)
                                                  Text(
                                                    command.subtitle!,
                                                    style: UqoderType.uiSmall
                                                        .copyWith(
                                                          color: UqoderColors
                                                              .muted,
                                                        ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          if (command.shortcut != null)
                                            Text(
                                              command.shortcut!,
                                              style: UqoderType.uiSmall
                                                  .copyWith(
                                                    color: UqoderColors.muted,
                                                  ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
