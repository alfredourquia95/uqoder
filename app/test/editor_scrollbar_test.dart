import 'package:flutter_test/flutter_test.dart';
import 'package:uqoder/presentation/design_system/uqoder_theme.dart';
import 'package:uqoder/presentation/design_system/uqoder_tokens.dart';

/// Prueba de la corrección del scrollbar del editor (v0.1.1): la franja gris
/// del track ya no se dibuja sobre el texto; solo queda el thumb fino.
void main() {
  test('el scrollbar del editor no tiene track visible ni indicador de línea', () {
    final scrollbar = UqoderTheme.scrollbar;

    expect(scrollbar.trackVisibility, isFalse,
        reason: 'El track no debe pintarse: era la franja gris sobre el texto.');
    expect(scrollbar.trackColor, UqoderColors.transparent);
    expect(scrollbar.trackBorderColor, UqoderColors.transparent);
    expect(scrollbar.showLineNumberIndicator, isFalse);
    expect(scrollbar.thickness, UqoderSizes.scrollbarThickness);
    expect(scrollbar.thumbColor, isNotNull);
  });
}
