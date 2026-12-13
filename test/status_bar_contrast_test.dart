// Fleet defect: a status bar whose icons are the wrong colour for the surface
// behind them. A transparent or guessed app bar colour makes Flutter treat the
// bar as dark and paint light icons, which nearly vanish on a light canvas.
// These tests pin the overlay style to the surface brightness in both themes.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:securityplusprep/core/theme/app_theme.dart';

void main() {
  for (final brightness in [Brightness.dark, Brightness.light]) {
    test('status bar icons follow the surface in ${brightness.name} theme', () {
      final theme = AppTheme.build(brightness);
      final appBar = theme.appBarTheme;

      // The bar must paint a real colour, never a transparent one.
      expect(appBar.backgroundColor, isNotNull);
      expect(appBar.backgroundColor!.a, greaterThan(0),
          reason: 'transparent app bar colour makes Flutter guess the brightness');
      expect(appBar.backgroundColor, theme.colorScheme.surface);

      final style = appBar.systemOverlayStyle;
      expect(style, isNotNull, reason: 'no explicit systemOverlayStyle');

      final surfaceIsLight =
          ThemeData.estimateBrightnessForColor(theme.colorScheme.surface) ==
              Brightness.light;
      expect(style!.statusBarIconBrightness,
          surfaceIsLight ? Brightness.dark : Brightness.light,
          reason: 'status bar icons must contrast with the surface');
      expect(style.statusBarColor, Colors.transparent);
    });
  }

  test('overlay style flips with the colour it is given', () {
    final onLight = appBarOverlayStyle(const Color(0xFFF7F9FE));
    final onDark = appBarOverlayStyle(const Color(0xFF0E131A));
    expect(onLight.statusBarIconBrightness, Brightness.dark);
    expect(onDark.statusBarIconBrightness, Brightness.light);
  });
}
