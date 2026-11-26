import 'dart:async';

import 'package:flutter/material.dart';

import '../state/workbench_controller.dart';
import '../theme/uqoder_theme.dart';

final class WorkbenchPage extends StatefulWidget {
  const WorkbenchPage({super.key});

  @override
  State<WorkbenchPage> createState() => _WorkbenchPageState();
}

class _WorkbenchPageState extends State<WorkbenchPage> {
  late final WorkbenchController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WorkbenchController();
    unawaited(_controller.initialize());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, child) {
        return Scaffold(
          appBar: _buildAppBar(context),
          body: Row(
            children: [
              if (_controller.explorerVisible) ...[
                _buildExplorer(context),
                const VerticalDivider(width: 1),
              ],
              Expanded(child: _buildEditorArea(context)),
            ],
          ),
          bottomSheet: _controller.bottomPanelVisible
              ? _buildBottomPanel(context)
              : null,
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      title: const Text('uqoder'),
      actions: [
        IconButton(
          tooltip: 'Explorador (Ctrl/Cmd+E)',
          icon: const Icon(Icons.folder_outlined),
          onPressed: _controller.toggleExplorer,
        ),
        IconButton(
          tooltip: 'Panel inferior (Ctrl/Cmd+J)',
          icon: const Icon(Icons.terminal_outlined),
          onPressed: _controller.toggleBottomPanel,
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          icon: const Icon(Icons.save_outlined),
          label: const Text('Guardar'),
          onPressed: _onSavePressed,
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Paleta de comandos (Ctrl/Cmd+P)',
          icon: const Icon(Icons.search_outlined),
          onPressed: _onCommandPalettePressed,
        ),
      ],
    );
  }

  Widget _buildExplorer(BuildContext context) {
    return Container(
      width: 260,
      color: UqoderColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(Icons.storage, size: 18, color: UqoderColors.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _controller.workspaceName,
                    style: const TextStyle(
                      color: UqoderColors.text,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Actualizar',
                  icon: const Icon(Icons.refresh, size: 18),
                  onPressed: () => unawaited(_controller.refresh()),
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: UqoderColors.border),
          Expanded(
            child: ListView.builder(
              itemCount: _controller.entries.length,
              itemBuilder: (context, index) {
                final entry = _controller.entries[index];
                return ListTile(
                  leading: Icon(
                    entry.isDirectory
                        ? Icons.folder_outlined
                        : Icons.description_outlined,
                    size: 18,
                    color: UqoderColors.muted,
                  ),
                  title: Text(
                    entry.name,
                    style: TextStyle(color: UqoderColors.text, fontSize: 13),
                  ),
                  onTap: () => unawaited(_controller.openEntry(entry)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditorArea(BuildContext context) {
    final documents = _controller.documents;
    if (documents.isEmpty) {
      return _buildEmptyEditor(context);
    }
    final active = _controller.activeDocument;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildTabBar(documents, active),
        Expanded(
          child: Container(
            color: UqoderColors.background,
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: active.controller,
              maxLines: null,
              expands: true,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 14,
                color: UqoderColors.text,
                height: 1.5,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: active.path ?? active.name,
                hintStyle: TextStyle(color: UqoderColors.muted),
              ),
              onChanged: (_) => active.onTextChanged(),
            ),
          ),
        ),
        _buildStatusBar(active),
      ],
    );
  }

  Widget _buildEmptyEditor(BuildContext context) {
    return Container(
      color: UqoderColors.background,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.edit_outlined, size: 48, color: UqoderColors.muted),
          const SizedBox(height: 16),
          Text(
            'Abra un archivo o cree un documento para empezar',
            style: TextStyle(color: UqoderColors.muted, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(List<EditorDocument> documents, EditorDocument active) {
    return Container(
      height: 36,
      color: UqoderColors.surface,
      child: Row(
        children: [
          ...documents.asMap().entries.map((entry) {
            final index = entry.key;
            final doc = entry.value;
            final isActive = index == _controller.activeIndex;
            return GestureDetector(
              onTap: () => _controller.selectDocument(index),
              onSecondaryTap: () => _controller.closeDocument(index),
              child: Container(
                decoration: BoxDecoration(
                  color: isActive
                      ? UqoderColors.surfaceRaised
                      : Colors.transparent,
                  border: Border(
                    bottom: BorderSide(
                      color: isActive
                          ? UqoderColors.accent
                          : UqoderColors.border,
                      width: isActive ? 2 : 1,
                    ),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      doc.isDirty ? Icons.circle : Icons.fiber_manual_record,
                      size: 6,
                      color: doc.isDirty
                          ? UqoderColors.warning
                          : UqoderColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      doc.name,
                      style: TextStyle(
                        color: isActive
                            ? UqoderColors.text
                            : UqoderColors.muted,
                        fontSize: 13,
                        fontWeight: isActive
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _controller.closeDocument(index),
                      child: const Icon(
                        Icons.close,
                        size: 14,
                        color: UqoderColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: 'Nuevo documento',
              icon: const Icon(Icons.add, size: 18),
              onPressed: _controller.newDocument,
              constraints: const BoxConstraints(),
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBar(EditorDocument active) {
    return Container(
      height: 24,
      color: UqoderColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${active.lineCount} líneas · ${active.lengthBytes} bytes',
            style: const TextStyle(
              color: UqoderColors.muted,
              fontSize: 11,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(width: 16),
          Text(
            'rev ${active.revision}',
            style: const TextStyle(
              color: UqoderColors.muted,
              fontSize: 11,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(width: 16),
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: active.isDirty
                  ? UqoderColors.warning
                  : UqoderColors.success,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            active.isNative ? 'nativo' : 'memoria',
            style: const TextStyle(color: UqoderColors.muted, fontSize: 11),
          ),
          const Spacer(),
          Text(
            active.path ?? 'sin guardar',
            style: const TextStyle(color: UqoderColors.muted, fontSize: 11),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPanel(BuildContext context) {
    return Container(
      height: 200,
      color: UqoderColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(height: 1, color: UqoderColors.border),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Panel inferior — terminal y salida aún no implementados en este corte.\n'
                'Use Ctrl/Cmd+J para mostrar/ocultar.',
                style: TextStyle(color: UqoderColors.muted, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onSavePressed() async {
    try {
      await _controller.saveActive();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Guardado')));
      }
    } on SavePathRequiredException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Este documento no tiene ruta de guardado.'),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error al guardar: $error')));
      }
    }
  }

  void _onCommandPalettePressed() {
    // Placeholder: la paleta de comandos se implementa en un corte posterior.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Paleta de comandos — próximamente')),
    );
  }
}
