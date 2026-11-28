import 'package:code_forge/code_forge.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_highlight/re_highlight.dart';
import 'package:re_highlight/languages/bash.dart' as lang_bash;
import 'package:re_highlight/languages/c.dart' as lang_c;
import 'package:re_highlight/languages/cpp.dart' as lang_cpp;
import 'package:re_highlight/languages/css.dart' as lang_css;
import 'package:re_highlight/languages/dart.dart' as lang_dart;
import 'package:re_highlight/languages/go.dart' as lang_go;
import 'package:re_highlight/languages/java.dart' as lang_java;
import 'package:re_highlight/languages/javascript.dart' as lang_js;
import 'package:re_highlight/languages/json.dart' as lang_json;
import 'package:re_highlight/languages/kotlin.dart' as lang_kotlin;
import 'package:re_highlight/languages/markdown.dart' as lang_md;
import 'package:re_highlight/languages/perl.dart' as lang_perl;
import 'package:re_highlight/languages/python.dart' as lang_py;
import 'package:re_highlight/languages/ruby.dart' as lang_rb;
import 'package:re_highlight/languages/rust.dart' as lang_rs;
import 'package:re_highlight/languages/shell.dart' as lang_sh;
import 'package:re_highlight/languages/typescript.dart' as lang_ts;
import 'package:re_highlight/languages/xml.dart' as lang_xml;
import 'package:re_highlight/languages/yaml.dart' as lang_yaml;

import '../../domain/entities/document.dart';
import '../design_system/uqoder_theme.dart';
import '../design_system/uqoder_tokens.dart';

/// Devuelve el modo de resaltado de sintaxis según la extensión del archivo.
///
/// Si el lenguaje no está registrado se usa texto plano, así el editor nunca
/// falla por una extensión desconocida.
Mode? languageModeForPath(String path) {
  final extension = path.contains('.')
      ? path.substring(path.lastIndexOf('.')).toLowerCase()
      : '';
  return switch (extension) {
    '.dart' => lang_dart.langDart,
    '.py' => lang_py.langPython,
    '.js' || '.mjs' => lang_js.langJavascript,
    '.ts' => lang_ts.langTypescript,
    '.sh' => lang_sh.langShell,
    '.bash' => lang_bash.langBash,
    '.rb' => lang_rb.langRuby,
    '.pl' => lang_perl.langPerl,
    '.rs' => lang_rs.langRust,
    '.c' || '.h' => lang_c.langC,
    '.cpp' || '.cc' || '.hpp' => lang_cpp.langCpp,
    '.java' => lang_java.langJava,
    '.kt' => lang_kotlin.langKotlin,
    '.go' => lang_go.langGo,
    '.json' => lang_json.langJson,
    '.md' => lang_md.langMarkdown,
    '.yaml' || '.yml' => lang_yaml.langYaml,
    '.css' => lang_css.langCss,
    '.html' || '.xml' || '.svg' => lang_xml.langXml,
    _ => null,
  };
}

/// Panel del editor de código.
///
/// Envuelve `code_forge` y es dueño del [CodeForgeController]: el controlador
/// vive dentro de este widget y se recarga cuando cambia el documento activo.
/// El estado de documentos (dirty, deduplicación, guardado) NO vive aquí: este
/// widget solo emite [onChanged] con el texto nuevo y [onCursor] con la
/// posición del cursor; el [DocumentController] decide si hay cambios sin
/// guardar.
class EditorPane extends StatefulWidget {
  const EditorPane({
    required this.document,
    required this.onChanged,
    required this.onCursor,
    this.onSave,
    this.onRun,
    super.key,
  });

  /// Documento que se está editando. Puede ser `null` si no hay ninguno.
  final Document? document;

  /// Se llama con la ruta y el texto completo cada vez que el usuario edita.
  final void Function(String path, String text) onChanged;

  /// Se llama con la posición del cursor (línea y columna, base 1).
  final void Function(int line, int column) onCursor;

  /// Atajo Ctrl+S.
  final VoidCallback? onSave;

  /// Atajo Ctrl+R (guardar y ejecutar).
  final VoidCallback? onRun;

  @override
  State<EditorPane> createState() => EditorPaneState();
}

class EditorPaneState extends State<EditorPane> {
  late final CodeForgeController _controller;
  String? _loadedPath;

  /// `true` mientras se escribe el texto del documento dentro del editor; así
  /// el listener no reenvía el cambio como si lo hubiera tecleado el usuario.
  bool _applyingExternalText = false;

  @override
  void initState() {
    super.initState();
    // El controlador no admite texto inicial en el constructor: se asigna tras
    // crearlo, antes de registrar el listener para no emitir un cambio falso.
    _controller = CodeForgeController();
    _controller.text = widget.document?.text ?? '';
    _controller.addListener(_onControllerChanged);
    _loadedPath = widget.document?.path;
  }

  @override
  void didUpdateWidget(covariant EditorPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    final document = widget.document;
    final path = document?.path;
    if (path != null && path != _loadedPath) {
      // Cambio de documento: se carga su texto completo en el editor. La
      // bandera evita que el listener lo trate como edición del usuario.
      _applyingExternalText = true;
      _controller.text = document!.text;
      _applyingExternalText = false;
      _loadedPath = path;
    }
  }

  void _onControllerChanged() {
    if (_applyingExternalText) return;
    final document = widget.document;
    if (document == null) return;
    final text = _controller.text;
    if (text != document.text) {
      widget.onChanged(document.path, text);
    }
    final offset = _controller.selection.baseOffset.clamp(0, text.length);
    final before = text.substring(0, offset);
    final line = '\n'.allMatches(before).length + 1;
    final lastBreak = before.lastIndexOf('\n');
    final column = offset - lastBreak;
    widget.onCursor(line, column);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final document = widget.document;
    if (document == null) {
      return ColoredBox(
        color: UqoderColors.bg2,
        child: Center(
          child: Text(
            'Abre un archivo del explorador para empezar a editar.',
            style: UqoderType.ui.copyWith(color: UqoderColors.muted),
          ),
        ),
      );
    }

    return CallbackShortcuts(
      bindings: {
        // Ctrl+S guarda y Ctrl+R guarda y ejecuta; code_forge no usa estas
        // combinaciones, así que llegan hasta aquí cuando el editor enfoca.
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): () =>
            widget.onSave?.call(),
        const SingleActivator(LogicalKeyboardKey.keyR, control: true): () =>
            widget.onRun?.call(),
      },
      child: Focus(
        child: CodeForge(
          controller: _controller,
          editorTheme: UqoderTheme.codeForgeEditor,
          language: languageModeForPath(document.path),
          textStyle: UqoderType.code.copyWith(color: UqoderColors.text),
          selectionStyle: UqoderTheme.codeSelection,
          gutterStyle: UqoderTheme.gutter,
          suggestionStyle: UqoderTheme.suggestions,
          hoverDetailsStyle: UqoderTheme.hover,
          bracketPairStyle: UqoderTheme.bracketPair,
          scrollbarDecoration: UqoderTheme.scrollbar,
          enableGutter: true,
          enableGuideLines: true,
          enableMinimap: false,
          enableFolding: false,
          lineWrap: false,
          useSpaceAsTab: true,
          tabSize: 2,
        ),
      ),
    );
  }
}
