import 'package:material_ui/material_ui.dart';
import 'package:xterm/xterm.dart';

abstract final class UqoderColors {
  static const background = Color(0xFF0B100E);
  static const surface = Color(0xFF121916);
  static const raised = Color(0xFF1A241F);
  static const border = Color(0xFF2B3932);
  static const text = Color(0xFFE6F0EA);
  static const muted = Color(0xFF91A59A);
  static const accent = Color(0xFF80E1B2);
  static const danger = Color(0xFFFF8D85);
}

abstract final class UqoderTheme {
  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: UqoderColors.accent,
      onPrimary: UqoderColors.background,
      surface: UqoderColors.surface,
      onSurface: UqoderColors.text,
      error: UqoderColors.danger,
      outline: UqoderColors.border,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: UqoderColors.background,
      dividerColor: UqoderColors.border,
      appBarTheme: const AppBarTheme(
        backgroundColor: UqoderColors.surface,
        foregroundColor: UqoderColors.text,
        elevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: UqoderColors.surface,
        indicatorColor: UqoderColors.raised,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: UqoderColors.surface,
        indicatorColor: UqoderColors.raised,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: UqoderColors.raised,
        contentTextStyle: TextStyle(color: UqoderColors.text),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: UqoderColors.border),
        ),
      ),
    );
  }

  static const terminal = TerminalTheme(
    cursor: UqoderColors.accent,
    selection: Color(0x664D8F70),
    foreground: UqoderColors.text,
    background: UqoderColors.background,
    black: Color(0xFF0B100E),
    red: Color(0xFFFF8D85),
    green: Color(0xFF80E1B2),
    yellow: Color(0xFFE7C77B),
    blue: Color(0xFF82AFFF),
    magenta: Color(0xFFC6A0F6),
    cyan: Color(0xFF75D9D0),
    white: Color(0xFFE6F0EA),
    brightBlack: Color(0xFF65776C),
    brightRed: Color(0xFFFFB4AB),
    brightGreen: Color(0xFFA4F4C9),
    brightYellow: Color(0xFFF5DFA4),
    brightBlue: Color(0xFFB1C5FF),
    brightMagenta: Color(0xFFE0BBFF),
    brightCyan: Color(0xFFA0F0E9),
    brightWhite: Color(0xFFFFFFFF),
    searchHitBackground: Color(0xFF5A4C24),
    searchHitBackgroundCurrent: Color(0xFF806B2F),
    searchHitForeground: UqoderColors.text,
  );
}
