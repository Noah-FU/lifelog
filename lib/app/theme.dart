import 'package:material_ui/material_ui.dart';

import 'design_tokens.dart';

class AppTheme {
  const AppTheme._();

  static const seedColor = Color(0xFF4F8EF7);

  static ThemeData light([AppThemeStyle style = AppThemeStyle.classic]) =>
      _build(Brightness.light, style);

  static ThemeData dark([AppThemeStyle style = AppThemeStyle.classic]) =>
      _build(Brightness.dark, style);

  static ThemeData warm() => _build(Brightness.light, AppThemeStyle.warm);

  /// Warm + dark currently falls back to the classic dark palette: the design
  /// spec only defines light tokens, and this guarantees text contrast.
  static ThemeData _build(Brightness brightness, AppThemeStyle style) {
    final effective = brightness == Brightness.dark
        ? AppThemeStyle.classic
        : style;
    return effective == AppThemeStyle.warm ? _warm() : _classic(brightness);
  }

  static ThemeData _classic(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );
    final isDark = brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: <ThemeExtension<dynamic>>[AppDesignTokens.classic(scheme)],
      scaffoldBackgroundColor:
          isDark ? scheme.surface : scheme.surfaceContainerLowest,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: isDark ? scheme.surface : scheme.surfaceContainerLowest,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        backgroundColor: isDark ? scheme.surface : scheme.surfaceContainerLowest,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      visualDensity: VisualDensity.standard,
    );
  }

  /// Warm design system (design spec §2): explicit tokens on top of a seeded
  /// scheme, so surface/container roles stay complete while page, card and
  /// border colors match the spec exactly.
  static ThemeData _warm() {
    final t = AppDesignTokens.warm;
    final scheme = ColorScheme.fromSeed(
      seedColor: t.brand,
      brightness: Brightness.light,
    ).copyWith(
      primary: t.brandDeep,
      onPrimary: Colors.white,
      primaryContainer: t.brandLight,
      onPrimaryContainer: t.primaryText,
      secondary: t.brand,
      onSecondary: t.primaryText,
      surface: t.cardBackground,
      onSurface: t.primaryText,
      onSurfaceVariant: t.secondaryText,
      surfaceContainerLowest: t.pageBackground,
      surfaceContainerLow: t.cardBackground,
      surfaceContainer: t.brandLight,
      surfaceContainerHigh: t.brandLight,
      surfaceContainerHighest: t.brandLight,
      outline: t.border,
      outlineVariant: t.border,
      error: t.error,
      onError: Colors.white,
    );

    Color navColor(Set<WidgetState> states) =>
        states.contains(WidgetState.selected) ? t.brandDeep : t.secondaryText;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: const <ThemeExtension<dynamic>>[AppDesignTokens.warm],
      scaffoldBackgroundColor: t.pageBackground,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: t.pageBackground,
        foregroundColor: t.primaryText,
        iconTheme: IconThemeData(color: t.primaryText),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: t.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: t.border),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        backgroundColor: t.pageBackground,
        indicatorColor: t.brandLight,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(color: navColor(states)),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: navColor(states),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: t.brand,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: t.brandDeep,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      dividerTheme: DividerThemeData(color: t.border, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.cardBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: t.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: t.border),
        ),
      ),
      visualDensity: VisualDensity.standard,
    );
  }
}
