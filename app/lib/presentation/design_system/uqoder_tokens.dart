import 'package:flutter/widgets.dart';

/// Paleta única del producto.
///
/// Ningún widget debe declarar colores propios: todos salen de aquí. Los
/// valores base son los del sprint v0.2; los derivados (selección, hover,
/// scrim) se calculan a partir de ellos y también viven en este archivo.
abstract final class UqoderColors {
  static const bg0 = Color(0xFF141414);
  static const bg1 = Color(0xFF1B1B1B);
  static const bg2 = Color(0xFF1F1F1F);
  static const border = Color(0xFF2A2A2A);
  static const text = Color(0xFFD4D4D4);
  static const muted = Color(0xFF8A8A8A);
  static const accent = Color(0xFF3DDC97);
  static const error = Color(0xFFF44747);
  static const warn = Color(0xFFCCA700);
  static const ok = Color(0xFF89D185);

  static const transparent = Color(0x00000000);
  static const scrim = Color(0x99000000);
  static const hover = Color(0x14FFFFFF);
  static const activeLine = Color(0xFF242424);
  static const selection = Color(0x553DDC97);
  static const cursor = accent;

  /// Separador de paneles: verde acento atenuado (v0.1.1).
  static final panelDivider = accent.withValues(alpha: 0.55);

  /// Semáforo estilo macOS de la barra del terminal (v0.1.1).
  static const macClose = Color(0xFFFF5F57);
  static const macMinimize = Color(0xFFFEBC2E);
  static const macMaximize = Color(0xFF28C840);

  // Paleta ANSI del terminal, alineada con la paleta de la interfaz.
  static const ansiBlack = Color(0xFF141414);
  static const ansiRed = error;
  static const ansiGreen = accent;
  static const ansiYellow = warn;
  static const ansiBlue = Color(0xFF82AFFF);
  static const ansiMagenta = Color(0xFFC6A0F6);
  static const ansiCyan = Color(0xFF75D9D0);
  static const ansiWhite = text;
  static const ansiBrightBlack = Color(0xFF65776C);
  static const ansiBrightRed = Color(0xFFFFB4AB);
  static const ansiBrightGreen = Color(0xFFA4F4C9);
  static const ansiBrightYellow = Color(0xFFF5DFA4);
  static const ansiBrightBlue = Color(0xFFB1C5FF);
  static const ansiBrightMagenta = Color(0xFFE0BBFF);
  static const ansiBrightCyan = Color(0xFFA0F0E9);
  static const ansiBrightWhite = Color(0xFFFFFFFF);
}

/// Tipografía del producto: Inter para UI y JetBrains Mono para código.
abstract final class UqoderType {
  static const ui = TextStyle(
    fontFamily: 'Inter',
    fontSize: 13,
    height: 1.35,
  );
  static const uiSmall = TextStyle(
    fontFamily: 'Inter',
    fontSize: 11,
    height: 1.3,
  );
  static const uiMedium = TextStyle(
    fontFamily: 'Inter',
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.35,
  );
  static const uiStrong = TextStyle(
    fontFamily: 'Inter',
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.35,
  );
  static const title = TextStyle(
    fontFamily: 'Inter',
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );
  static const code = TextStyle(
    fontFamily: 'JetBrainsMono',
    fontSize: 13.5,
    height: 1.5,
  );
  static const codeSmall = TextStyle(
    fontFamily: 'JetBrainsMono',
    fontSize: 12,
    height: 1.45,
  );
}

/// Escala de espaciado en múltiplos de 4.
abstract final class UqoderSpace {
  static const x1 = 4.0;
  static const x2 = 8.0;
  static const x3 = 12.0;
  static const x4 = 16.0;
  static const x5 = 20.0;
  static const x6 = 24.0;
}

/// Radios de la interfaz.
abstract final class UqoderRadius {
  static const control = 4.0;
  static const popup = 6.0;
  static const pill = 999.0;
}

/// Medidas fijas de las piezas del workbench.
abstract final class UqoderSizes {
  static const activityBar = 48.0;
  static const statusBar = 22.0;
  static const header = 44.0;
  static const tabs = 38.0;
  static const breadcrumbs = 30.0;
  static const splitter = 6.0;
  static const sidebarMin = 180.0;
  static const sidebarMax = 420.0;
  static const bottomMin = 120.0;
  static const bottomMax = 520.0;

  /// Alto de la barra estilo macOS sobre el terminal (v0.1.1).
  static const terminalChrome = 32.0;

  /// Diámetro de cada botón del semáforo macOS (v0.1.1).
  static const trafficLight = 12.0;

  /// Alto compacto de la fila de teclas extra (v0.1.1; antes 44 px fijos).
  static const extraKeysCompact = 30.0;

  /// Grosor del scrollbar del editor (v0.1.1).
  static const scrollbarThickness = 6.0;

  /// Breakpoints responsive del workbench, en píxeles lógicos de ancho.
  ///
  /// >= [breakpointWide]: layout completo. Entre [breakpointCompact] y
  /// [breakpointWide]: la barra lateral flota sobre el contenido. Por debajo
  /// de [breakpointCompact]: navegación inferior con un panel a la vez.
  static const breakpointWide = 840.0;
  static const breakpointCompact = 600.0;
}

/// Duraciones y curva compartidas.
abstract final class UqoderMotion {
  static const fast = Duration(milliseconds: 120);
  static const base = Duration(milliseconds: 180);
  static const slow = Duration(milliseconds: 240);
  static const palette = Duration(milliseconds: 150);
  static const cursorBlink = Duration(milliseconds: 530);
  static const curve = Curves.easeOutCubic;
}
