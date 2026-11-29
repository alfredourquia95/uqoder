import 'package:code_forge/code_forge.dart';
import 'package:material_ui/material_ui.dart';
import 'package:re_highlight/styles/vs2015.dart';
import 'package:xterm/xterm.dart';

import 'uqoder_tokens.dart';

/// Tema Material y tema del editor derivados exclusivamente de los tokens.
///
/// Aquí se concentra la traducción de la paleta a las APIs de Flutter,
/// code_forge y xterm. Ningún componente debe declarar colores por su cuenta.
abstract final class UqoderTheme {
  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: UqoderColors.accent,
      onPrimary: UqoderColors.bg0,
      surface: UqoderColors.bg1,
      onSurface: UqoderColors.text,
      error: UqoderColors.error,
      outline: UqoderColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: UqoderColors.bg0,
      canvasColor: UqoderColors.bg1,
      cardColor: UqoderColors.bg1,
      dividerColor: UqoderColors.border,
      dividerTheme: const DividerThemeData(
        color: UqoderColors.border,
        thickness: 1,
        space: 1,
      ),
      iconTheme: const IconThemeData(color: UqoderColors.muted, size: 18),
      textTheme: const TextTheme(
        bodyMedium: UqoderType.ui,
        bodySmall: UqoderType.uiSmall,
        titleMedium: UqoderType.uiMedium,
        titleLarge: UqoderType.title,
        labelLarge: UqoderType.uiMedium,
        labelSmall: UqoderType.uiSmall,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: UqoderColors.bg1,
        foregroundColor: UqoderColors.text,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: UqoderType.uiStrong,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: UqoderColors.bg1,
        indicatorColor: UqoderColors.activeLine,
        labelTextStyle: WidgetStatePropertyAll(UqoderType.uiSmall),
        iconTheme: WidgetStatePropertyAll(
          IconThemeData(color: UqoderColors.muted, size: 20),
        ),
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: UqoderColors.bg0,
        indicatorColor: UqoderColors.activeLine,
        selectedIconTheme: IconThemeData(color: UqoderColors.accent, size: 20),
        unselectedIconTheme: IconThemeData(color: UqoderColors.muted, size: 20),
        selectedLabelTextStyle: UqoderType.uiSmall,
        unselectedLabelTextStyle: UqoderType.uiSmall,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: UqoderColors.bg1,
        contentTextStyle: UqoderType.ui,
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: UqoderColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: UqoderColors.accent),
        ),
        labelStyle: UqoderType.uiSmall,
        hintStyle: TextStyle(color: UqoderColors.muted),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: UqoderColors.bg1,
          border: Border.all(color: UqoderColors.border),
          borderRadius: BorderRadius.circular(UqoderRadius.control),
        ),
        textStyle: UqoderType.uiSmall.copyWith(color: UqoderColors.text),
      ),
    );
  }

  /// Tema del emulador de terminal.
  static const terminal = TerminalTheme(
    cursor: UqoderColors.cursor,
    selection: UqoderColors.selection,
    foreground: UqoderColors.text,
    background: UqoderColors.bg2,
    black: UqoderColors.ansiBlack,
    red: UqoderColors.ansiRed,
    green: UqoderColors.ansiGreen,
    yellow: UqoderColors.ansiYellow,
    blue: UqoderColors.ansiBlue,
    magenta: UqoderColors.ansiMagenta,
    cyan: UqoderColors.ansiCyan,
    white: UqoderColors.ansiWhite,
    brightBlack: UqoderColors.ansiBrightBlack,
    brightRed: UqoderColors.ansiBrightRed,
    brightGreen: UqoderColors.ansiBrightGreen,
    brightYellow: UqoderColors.ansiBrightYellow,
    brightBlue: UqoderColors.ansiBrightBlue,
    brightMagenta: UqoderColors.ansiBrightMagenta,
    brightCyan: UqoderColors.ansiBrightCyan,
    brightWhite: UqoderColors.ansiBrightWhite,
    searchHitBackground: UqoderColors.activeLine,
    searchHitBackgroundCurrent: UqoderColors.selection,
    searchHitForeground: UqoderColors.text,
  );

  /// Tema de sintaxis de code_forge con el fondo y el texto del producto.
  static final Map<String, TextStyle> codeForgeEditor = {
    ...vs2015Theme,
    'root': (vs2015Theme['root'] ?? const TextStyle()).copyWith(
      backgroundColor: UqoderColors.bg2,
      color: UqoderColors.text,
    ),
    'comment': const TextStyle(
      color: UqoderColors.muted,
      fontStyle: FontStyle.italic,
    ),
  };

  /// Cursor y selección del editor de código.
  static final CodeSelectionStyle codeSelection = CodeSelectionStyle(
    cursorColor: UqoderColors.accent,
    selectionColor: UqoderColors.selection,
    cursorBubbleColor: UqoderColors.accent,
  );

  /// Gutter con fondo del editor y números activos/inactivos.
  static final GutterStyle gutter = GutterStyle(
    backgroundColor: UqoderColors.bg2,
    lineNumberStyle: UqoderType.codeSmall.copyWith(color: UqoderColors.muted),
    activeLineNumberColor: UqoderColors.text,
    inactiveLineNumberColor: UqoderColors.muted,
    errorLineNumberColor: UqoderColors.error,
    warningLineNumberColor: UqoderColors.warn,
  );

  /// Popup de sugerencias sobre `bg1` con borde del producto.
  static final SuggestionStyle suggestions = SuggestionStyle(
    elevation: 8,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(UqoderRadius.popup),
    ),
    backgroundColor: UqoderColors.bg1,
    focusColor: UqoderColors.hover,
    hoverColor: UqoderColors.hover,
    splashColor: UqoderColors.selection,
    textStyle: UqoderType.ui.copyWith(color: UqoderColors.text),
    selectedBackgroundColor: UqoderColors.selection,
    borderColor: UqoderColors.border,
    borderWidth: 1,
    labelTextStyle: UqoderType.ui.copyWith(color: UqoderColors.text),
    detailTextStyle: UqoderType.uiSmall.copyWith(color: UqoderColors.muted),
    typeTextStyle: UqoderType.uiSmall.copyWith(
      color: UqoderColors.muted,
      fontStyle: FontStyle.italic,
    ),
  );

  /// Documentación flotante de LSP con el mismo lenguaje visual.
  static final HoverDetailsStyle hover = HoverDetailsStyle(
    elevation: 8,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(UqoderRadius.popup),
    ),
    backgroundColor: UqoderColors.bg1,
    focusColor: UqoderColors.hover,
    hoverColor: UqoderColors.hover,
    splashColor: UqoderColors.selection,
    textStyle: UqoderType.ui.copyWith(color: UqoderColors.text),
  );

  /// Resalta el par de corchetes activo con el acento del producto.
  static final BracketPairStyle bracketPair = BracketPairStyle(
    color: UqoderColors.selection,
  );

  /// Barra de scroll discreta del editor: sin track (la franja gris cubría el
  /// texto), thumb fino semitransparente y sin indicador de línea (v0.1.1).
  static final ScrollbarDecoration scrollbar = ScrollbarDecoration(
    showLineNumberIndicator: false,
    thumbColor: UqoderColors.muted.withValues(alpha: 0.45),
    thickness: UqoderSizes.scrollbarThickness,
    thumbVisibility: true,
    trackVisibility: false,
    trackColor: UqoderColors.transparent,
    trackBorderColor: UqoderColors.transparent,
    interactive: true,
  );
}
