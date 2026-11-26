import 'package:flutter/material.dart';

abstract final class UqoderColors {
  static const background = Color(0xFF101216);
  static const surface = Color(0xFF171A20);
  static const surfaceRaised = Color(0xFF1D222B);
  static const border = Color(0xFF2B323E);
  static const text = Color(0xFFE7EBF2);
  static const muted = Color(0xFF8D99AA);
  static const accent = Color(0xFF8B9DFF);
  static const accentBright = Color(0xFFB4C0FF);
  static const success = Color(0xFF7BD9B0);
  static const warning = Color(0xFFE7BD7A);
}

abstract final class UqoderTheme {
  static ThemeData get dark {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: UqoderColors.accent,
          brightness: Brightness.dark,
        ).copyWith(
          primary: UqoderColors.accent,
          onPrimary: const Color(0xFF11152A),
          surface: UqoderColors.surface,
          onSurface: UqoderColors.text,
          outline: UqoderColors.border,
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: UqoderColors.background,
      dividerColor: UqoderColors.border,
      textTheme: Typography.whiteMountainView.apply(
        bodyColor: UqoderColors.text,
        displayColor: UqoderColors.text,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: UqoderColors.surface,
        foregroundColor: UqoderColors.text,
        elevation: 0,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: UqoderColors.surfaceRaised,
          border: Border.all(color: UqoderColors.border),
          borderRadius: BorderRadius.circular(6),
        ),
        textStyle: const TextStyle(color: UqoderColors.text, fontSize: 12),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: UqoderColors.surfaceRaised,
        contentTextStyle: TextStyle(color: UqoderColors.text),
      ),
    );
  }
}
