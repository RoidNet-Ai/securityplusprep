import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic colors. The raw brand constants are brightness-agnostic;
/// anything drawn as text or an icon MUST go through [AppColors.correct],
/// [AppColors.wrong] or [AppColors.warning], which return a shade that
/// meets WCAG AA (>= 4.5:1) against the current theme's surfaces.
/// Status bar style that follows the colour actually drawn behind it.
SystemUiOverlayStyle appBarOverlayStyle(Color surface) {
  final onLight = ThemeData.estimateBrightnessForColor(surface) == Brightness.light;
  return (onLight ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light).copyWith(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: onLight ? Brightness.dark : Brightness.light,
    statusBarBrightness: onLight ? Brightness.light : Brightness.dark,
    systemNavigationBarColor: surface,
    systemNavigationBarIconBrightness: onLight ? Brightness.dark : Brightness.light,
  );
}

class AppColors {
  static const Color seed = Color(0xFF00D1FF); // electric cyan
  static const Color slate = Color(0xFF0E131A); // dark slate canvas

  // Light-theme shades: AA on surface (#F7F9FE) and cards.
  static const Color _correctLight = Color(0xFF1B7340); // 5.6:1 / 5.0:1
  static const Color _wrongLight = Color(0xFFB3261E); //   6.2:1 / 5.6:1
  static const Color _warningLight = Color(0xFF7A4E00); // 6.8:1 / 6.1:1

  // Dark-theme shades: AA on dark surface and cards.
  static const Color _correctDark = Color(0xFF7BD89B); // 10.7:1
  static const Color _wrongDark = Color(0xFFF2B8B5); //   10.8:1
  static const Color _warningDark = Color(0xFFF2C66D); // 11.5:1

  static bool _isLight(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light;

  static Color correct(BuildContext context) =>
      _isLight(context) ? _correctLight : _correctDark;
  static Color wrong(BuildContext context) =>
      _isLight(context) ? _wrongLight : _wrongDark;
  static Color warning(BuildContext context) =>
      _isLight(context) ? _warningLight : _warningDark;

  /// Translucent fill behind a correct/wrong choice tile. Alpha only,
  /// drawn under regular onSurface text, so it carries no contrast duty.
  static Color correctFill(BuildContext context) =>
      correct(context).withValues(alpha: 0.12);
  static Color wrongFill(BuildContext context) =>
      wrong(context).withValues(alpha: 0.12);
}

class AppTheme {
  /// Every locale draws with a face the app carries: Almarai for Arabic and
  /// Noto Sans for the Latin ones (both SIL OFL, shipped in assets/fonts,
  /// never fetched at run time).
  ///
  /// This used to leave Latin locales on the platform font, which looked fine
  /// on a phone and was wrong for the store set: an English frame drawn in the
  /// device's own face cannot be reproduced on another machine, and a glyph the
  /// platform happens to lack draws a box on a screen nobody inspected. Naming
  /// both faces makes the frame a picture of this app rather than of a font
  /// stack that varies by device.
  static ThemeData forLocale(ThemeData t, Locale locale) {
    final family = locale.languageCode == 'ar' ? 'Almarai' : 'Noto Sans';
    return t.copyWith(
      textTheme: t.textTheme.apply(fontFamily: family),
      primaryTextTheme: t.primaryTextTheme.apply(fontFamily: family),
    );
  }

  /// Width at which the layout stops being a phone layout. An iPad in
  /// portrait is 768-1024 logical pixels wide; a large phone stays under
  /// 500, so 600 separates them without catching foldables half-open.
  static const double tabletBreakpoint = 600;

  static bool isTabletWidth(double width) => width >= tabletBreakpoint;

  /// Serious exam tool: dark slate, one electric accent, sharp corners,
  /// flat surfaces with hairline borders, dense type. No pastel anywhere.
  ///
  /// On a tablet the density relaxes and the type scale grows 1.3x:
  /// compact density, dense tiles and phone type are what left the iPad
  /// screens huddled in the top half with small text. The system text
  /// scale is never pinned; it still applies on top of these sizes.
  static ThemeData build(Brightness brightness, {bool tablet = false}) {
    final dark = brightness == Brightness.dark;
    final scheme = dark
        ? const ColorScheme(
            brightness: Brightness.dark,
            primary: Color(0xFF00D1FF),
            onPrimary: Color(0xFF00141C),
            secondary: Color(0xFF00D1FF),
            onSecondary: Color(0xFF00141C),
            error: Color(0xFFFF6B6B),
            onError: Color(0xFF1A0000),
            surface: Color(0xFF0E131A),
            onSurface: Color(0xFFE6EDF5),
            onSurfaceVariant: Color(0xFF9AA8BA),
            outline: Color(0xFF2B3544),
            outlineVariant: Color(0xFF1F2733),
            surfaceContainerLowest: Color(0xFF0A0E13),
            surfaceContainerLow: Color(0xFF121821),
            surfaceContainer: Color(0xFF151C26),
            surfaceContainerHigh: Color(0xFF1B2330),
            surfaceContainerHighest: Color(0xFF222C3B),
          )
        : const ColorScheme(
            brightness: Brightness.light,
            primary: Color(0xFF005FCC),
            onPrimary: Color(0xFFFFFFFF),
            secondary: Color(0xFF005FCC),
            onSecondary: Color(0xFFFFFFFF),
            error: Color(0xFFB3261E),
            onError: Color(0xFFFFFFFF),
            surface: Color(0xFFEEF1F5),
            onSurface: Color(0xFF0E131A),
            onSurfaceVariant: Color(0xFF4A5666),
            outline: Color(0xFFA9B3C1),
            outlineVariant: Color(0xFFD0D6DF),
            surfaceContainerLowest: Color(0xFFFFFFFF),
            surfaceContainerLow: Color(0xFFF7F9FB),
            surfaceContainer: Color(0xFFFFFFFF),
            surfaceContainerHigh: Color(0xFFE4E9EF),
            surfaceContainerHighest: Color(0xFFDDE3EA),
          );
    const sharp = 3.0;
    final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(sharp),
        side: BorderSide(color: scheme.outline));
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      visualDensity: tablet ? VisualDensity.standard : VisualDensity.compact,
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1, thickness: 1),
    );
    final tt = base.textTheme;
    final scale = tablet ? 1.3 : 1.0;
    return base.copyWith(
      // Tighter, more technical scale than the default Material one.
      textTheme: tt.copyWith(
        headlineSmall: tt.headlineSmall?.copyWith(
            fontSize: 21 * scale, fontWeight: FontWeight.w700, letterSpacing: -0.3, height: 1.2),
        titleLarge: tt.titleLarge?.copyWith(
            fontSize: 17 * scale, fontWeight: FontWeight.w700, letterSpacing: -0.2),
        titleMedium: tt.titleMedium?.copyWith(
            fontSize: 15 * scale, fontWeight: FontWeight.w600, letterSpacing: 0),
        titleSmall: tt.titleSmall?.copyWith(fontSize: 13 * scale, fontWeight: FontWeight.w600),
        bodyLarge: tt.bodyLarge?.copyWith(fontSize: 15 * scale, height: 1.35),
        bodyMedium: tt.bodyMedium?.copyWith(fontSize: 13.5 * scale, height: 1.35),
        bodySmall: tt.bodySmall?.copyWith(fontSize: 12 * scale, height: 1.3),
        labelLarge: tt.labelLarge?.copyWith(
            fontSize: 13 * scale, fontWeight: FontWeight.w700, letterSpacing: 0.4),
        labelSmall: tt.labelSmall?.copyWith(
            fontSize: 11 * scale, fontWeight: FontWeight.w700, letterSpacing: 0.8),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainer,
        shape: shape,
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        shape: Border(bottom: BorderSide(color: scheme.outline)),
        // Status bar icons must follow the colour actually drawn behind them.
        // A transparent or guessed app bar colour makes Flutter treat the bar
        // as dark and paint light icons, which vanish on a light canvas.
        systemOverlayStyle: appBarOverlayStyle(scheme.surface),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(sharp)),
          minimumSize: Size(64, tablet ? 58 : 46), // not fromHeight: infinity breaks buttons in a Column
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(sharp)),
          side: BorderSide(color: scheme.outline),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(sharp)),
        side: BorderSide(color: scheme.outline),
      ),
      listTileTheme: ListTileThemeData(dense: !tablet),
      iconTheme: IconThemeData(size: tablet ? 30 : 24),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(sharp)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.outlineVariant,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(sharp),
            borderSide: BorderSide(color: scheme.outline)),
      ),
    );
  }
}


/// Tablet layout wrapper, applied once in the app builder so every route
/// gets it: larger type, relaxed density, and the content column
/// centred at a readable width instead of stretching edge to edge.
///
/// Below the breakpoint the child is returned untouched, so the phone
/// layout is byte-for-byte the one that shipped.
class TabletLayout extends StatelessWidget {
  const TabletLayout({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (!AppTheme.isTabletWidth(media.size.width)) return child;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Theme(
            data: AppTheme.forLocale(
                AppTheme.build(theme.brightness, tablet: true), locale),
            child: child,
          ),
        ),
      ),
    );
  }
}
