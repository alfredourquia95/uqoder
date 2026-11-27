import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:xterm/xterm.dart' hide TerminalController;

import '../terminal/terminal_controller.dart';
import 'uqoder_theme.dart';

final class TerminalPanel extends StatelessWidget {
  const TerminalPanel({required this.controller, super.key});

  final TerminalController controller;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: UqoderColors.background,
      child: Column(
        children: [
          SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.only(left: 16, right: 4),
              child: Row(
                children: [
                  const Icon(Icons.terminal, size: 18),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      controller.description,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Reiniciar terminal',
                    onPressed: () => unawaited(controller.restart()),
                    icon: const Icon(Icons.restart_alt),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (controller.status == TerminalStatus.starting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (controller.status == TerminalStatus.error) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: UqoderColors.danger,
                size: 36,
              ),
              const SizedBox(height: 16),
              Text(
                controller.error ?? 'Error desconocido',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => unawaited(controller.restart()),
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    return TerminalView(
      controller.terminal,
      theme: UqoderTheme.terminal,
      textStyle: const TerminalStyle(fontSize: 14, height: 1.25),
      padding: const EdgeInsets.all(12),
      autofocus: true,
      alwaysShowCursor: controller.status == TerminalStatus.ready,
      deleteDetection: Platform.isAndroid,
      readOnly: controller.status != TerminalStatus.ready,
    );
  }
}
