import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/design_tokens.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/providers/settings_provider.dart';

const _currencies = [
  'CNY',
  'USD',
  'EUR',
  'GBP',
  'JPY',
  'HKD',
  'TWD',
  'AUD',
  'CAD',
  'KRW',
];

/// C-01 Settings — language, theme and default currency (PRD §8.1, §8.2).
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final settings = ref.watch(settingsProvider).valueOrNull ?? const AppSettings();
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(strings.settingsTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: Text(strings.languageLabel),
                    trailing: DropdownButton<AppLanguage>(
                      value: settings.language,
                      underline: const SizedBox.shrink(),
                      items: [
                        DropdownMenuItem(
                          value: AppLanguage.en,
                          child: Text(strings.english),
                        ),
                        DropdownMenuItem(
                          value: AppLanguage.zh,
                          child: Text(strings.chinese),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) notifier.setLanguage(value);
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(strings.theme),
                    trailing: DropdownButton<ThemeMode>(
                      value: settings.themeMode,
                      underline: const SizedBox.shrink(),
                      items: [
                        DropdownMenuItem(
                          value: ThemeMode.system,
                          child: Text(strings.themeSystem),
                        ),
                        DropdownMenuItem(
                          value: ThemeMode.light,
                          child: Text(strings.themeLight),
                        ),
                        DropdownMenuItem(
                          value: ThemeMode.dark,
                          child: Text(strings.themeDark),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) notifier.setThemeMode(value);
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(strings.themeStyle),
                    trailing: DropdownButton<AppThemeStyle>(
                      value: settings.themeStyle,
                      underline: const SizedBox.shrink(),
                      items: [
                        DropdownMenuItem(
                          value: AppThemeStyle.classic,
                          child: Text(strings.themeStyleClassic),
                        ),
                        DropdownMenuItem(
                          value: AppThemeStyle.warm,
                          child: Text(strings.themeStyleWarm),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) notifier.setThemeStyle(value);
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: Text(strings.currency),
                    subtitle: Text(strings.currencyHint),
                    isThreeLine: true,
                    trailing: DropdownButton<String>(
                      value: settings.currency,
                      underline: const SizedBox.shrink(),
                      items: [
                        for (final code in _currencies)
                          DropdownMenuItem(value: code, child: Text(code)),
                      ],
                      onChanged: (value) {
                        if (value != null) notifier.setCurrency(value);
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.storage_outlined),
                title: Text(strings.storage),
                subtitle: Text(strings.storageOffline),
                isThreeLine: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
