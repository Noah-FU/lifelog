import 'package:material_ui/material_ui.dart';

/// Visual style of the app. This is an independent dimension from
/// [ThemeMode] (system / light / dark), so the two can be combined freely.
enum AppThemeStyle { classic, warm }

/// The three module home pages that own a warm-style illustration.
enum AppIllustration { events, shopping, prices }

/// Global design tokens for the warm design system (design spec §2).
///
/// Pages read these through [of] instead of hard-coding colors, so changing
/// one configuration affects the whole app. The classic style also exposes an
/// equivalent set derived from its [ColorScheme], which keeps pages free of
/// style branches.
@immutable
class AppDesignTokens extends ThemeExtension<AppDesignTokens> {
  const AppDesignTokens({
    required this.style,
    required this.brand,
    required this.brandDeep,
    required this.brandLight,
    required this.pageBackground,
    required this.cardBackground,
    required this.primaryText,
    required this.secondaryText,
    required this.border,
    required this.success,
    required this.error,
    required this.info,
  });

  final AppThemeStyle style;

  /// Primary brand orange (#F28C45): accent actions, selected state, charts.
  final Color brand;

  /// Deep orange (#B95720): filled buttons that need white text.
  final Color brandDeep;

  /// Light orange (#FFF3E8): selected chip / soft accent surface.
  final Color brandLight;

  final Color pageBackground;
  final Color cardBackground;
  final Color primaryText;
  final Color secondaryText;
  final Color border;

  /// Done state and price drop.
  final Color success;

  /// Error state and price rise.
  final Color error;

  final Color info;

  static const warm = AppDesignTokens(
    style: AppThemeStyle.warm,
    brand: Color(0xFFF28C45),
    brandDeep: Color(0xFFB95720),
    brandLight: Color(0xFFFFF3E8),
    pageBackground: Color(0xFFFFFBF7),
    cardBackground: Color(0xFFFFFFFF),
    primaryText: Color(0xFF292522),
    secondaryText: Color(0xFF8D8580),
    border: Color(0xFFF0EBE6),
    success: Color(0xFF3E8E5B),
    error: Color(0xFFC8503C),
    info: Color(0xFF3F7FBF),
  );

  static const _statusSuccess = Color(0xFF3E8E5B);
  static const _statusInfo = Color(0xFF3F7FBF);

  /// Tokens for the existing blue style, derived so classic rendering stays
  /// pixel-identical to before tokens were introduced.
  static AppDesignTokens classic(ColorScheme scheme) => AppDesignTokens(
        style: AppThemeStyle.classic,
        brand: scheme.primary,
        brandDeep: scheme.primary,
        brandLight: scheme.primaryContainer,
        pageBackground: scheme.surfaceContainerLowest,
        cardBackground: scheme.surfaceContainerLow,
        primaryText: scheme.onSurface,
        secondaryText: scheme.onSurfaceVariant,
        border: scheme.outlineVariant,
        success: _statusSuccess,
        error: scheme.error,
        info: _statusInfo,
      );

  static AppDesignTokens of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppDesignTokens>() ??
        AppDesignTokens.classic(theme.colorScheme);
  }

  /// Asset path for a module home illustration, or null for classic / dark.
  String? illustration(AppIllustration page) {
    if (style != AppThemeStyle.warm) return null;
    return switch (page) {
      AppIllustration.events => 'assets/illustrations/warm_events.jpg',
      AppIllustration.shopping => 'assets/illustrations/warm_shopping.jpg',
      AppIllustration.prices => 'assets/illustrations/warm_prices.jpg',
    };
  }

  @override
  AppDesignTokens copyWith({
    AppThemeStyle? style,
    Color? brand,
    Color? brandDeep,
    Color? brandLight,
    Color? pageBackground,
    Color? cardBackground,
    Color? primaryText,
    Color? secondaryText,
    Color? border,
    Color? success,
    Color? error,
    Color? info,
  }) =>
      AppDesignTokens(
        style: style ?? this.style,
        brand: brand ?? this.brand,
        brandDeep: brandDeep ?? this.brandDeep,
        brandLight: brandLight ?? this.brandLight,
        pageBackground: pageBackground ?? this.pageBackground,
        cardBackground: cardBackground ?? this.cardBackground,
        primaryText: primaryText ?? this.primaryText,
        secondaryText: secondaryText ?? this.secondaryText,
        border: border ?? this.border,
        success: success ?? this.success,
        error: error ?? this.error,
        info: info ?? this.info,
      );

  @override
  AppDesignTokens lerp(covariant ThemeExtension<AppDesignTokens>? other, double t) {
    if (other is! AppDesignTokens) return this;
    return AppDesignTokens(
      style: t < 0.5 ? style : other.style,
      brand: Color.lerp(brand, other.brand, t)!,
      brandDeep: Color.lerp(brandDeep, other.brandDeep, t)!,
      brandLight: Color.lerp(brandLight, other.brandLight, t)!,
      pageBackground: Color.lerp(pageBackground, other.pageBackground, t)!,
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      border: Color.lerp(border, other.border, t)!,
      success: Color.lerp(success, other.success, t)!,
      error: Color.lerp(error, other.error, t)!,
      info: Color.lerp(info, other.info, t)!,
    );
  }
}
