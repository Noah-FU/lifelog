import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/design_tokens.dart';
import '../l10n/app_strings.dart';
import '../utils/money.dart';

class AppSettings {
  const AppSettings({
    this.language = AppLanguage.en,
    this.themeMode = ThemeMode.system,
    this.themeStyle = AppThemeStyle.classic,
    this.currency = 'USD',
  });

  final AppLanguage language;
  final ThemeMode themeMode;
  final AppThemeStyle themeStyle;
  final String currency;

  AppSettings copyWith({
    AppLanguage? language,
    ThemeMode? themeMode,
    AppThemeStyle? themeStyle,
    String? currency,
  }) =>
      AppSettings(
        language: language ?? this.language,
        themeMode: themeMode ?? this.themeMode,
        themeStyle: themeStyle ?? this.themeStyle,
        currency: currency ?? this.currency,
      );
}

class SettingsNotifier extends AsyncNotifier<AppSettings> {
  static const _keyLanguage = 'settings.language';
  static const _keyTheme = 'settings.theme';
  static const _keyThemeStyle = 'settings.themeStyle';
  static const _keyCurrency = 'settings.currency';

  @override
  Future<AppSettings> build() async {
    final prefs = await SharedPreferences.getInstance();
    final languageIndex = prefs.getInt(_keyLanguage);
    final themeIndex = prefs.getInt(_keyTheme);
    final styleIndex = prefs.getInt(_keyThemeStyle);
    final deviceLocale = WidgetsBinding.instance.platformDispatcher.locale;
    return AppSettings(
      language: languageIndex != null &&
              languageIndex >= 0 &&
              languageIndex < AppLanguage.values.length
          ? AppLanguage.values[languageIndex]
          : AppLanguage.en,
      themeMode: themeIndex != null &&
              themeIndex >= 0 &&
              themeIndex < ThemeMode.values.length
          ? ThemeMode.values[themeIndex]
          : ThemeMode.system,
      themeStyle: styleIndex != null &&
              styleIndex >= 0 &&
              styleIndex < AppThemeStyle.values.length
          ? AppThemeStyle.values[styleIndex]
          : AppThemeStyle.classic,
      currency: prefs.getString(_keyCurrency) ??
          Money.currencyFromLocale(deviceLocale),
    );
  }

  Future<void> setLanguage(AppLanguage language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyLanguage, language.index);
    state = AsyncData((state.valueOrNull ?? const AppSettings()).copyWith(
      language: language,
    ));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyTheme, mode.index);
    state = AsyncData((state.valueOrNull ?? const AppSettings()).copyWith(
      themeMode: mode,
    ));
  }

  Future<void> setThemeStyle(AppThemeStyle style) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyThemeStyle, style.index);
    state = AsyncData((state.valueOrNull ?? const AppSettings()).copyWith(
      themeStyle: style,
    ));
  }

  Future<void> setCurrency(String currency) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCurrency, currency);
    state = AsyncData((state.valueOrNull ?? const AppSettings()).copyWith(
      currency: currency,
    ));
  }
}

final settingsProvider =
    AsyncNotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

final stringsProvider = Provider<AppStrings>((ref) {
  final settings = ref.watch(settingsProvider).valueOrNull ?? const AppSettings();
  return AppStrings(settings.language);
});
