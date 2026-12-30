import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/providers/settings_provider.dart';
import 'design_tokens.dart';
import 'router.dart';
import 'theme.dart';

class LifeLogApp extends ConsumerWidget {
  /// Preview hook for the warm style. Defaults to classic so the shipped
  /// appearance is unchanged until the settings entry is wired up.
  const LifeLogApp({
    super.key,
    this.themeStyle,
    this.debugShowCheckedModeBanner = true,
  });

  /// Optional preview override; when null the persisted setting is used.
  final AppThemeStyle? themeStyle;
  final bool debugShowCheckedModeBanner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings =
        ref.watch(settingsProvider).valueOrNull ?? const AppSettings();
    final router = ref.watch(routerProvider);
    final style = themeStyle ?? settings.themeStyle;
    return MaterialApp.router(
      title: 'LifeLog',
      debugShowCheckedModeBanner: debugShowCheckedModeBanner,
      theme: AppTheme.light(style),
      darkTheme: AppTheme.dark(style),
      themeMode: settings.themeMode,
      routerConfig: router,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('en'), Locale('zh')],
      locale: Locale(settings.language.name),
    );
  }
}
