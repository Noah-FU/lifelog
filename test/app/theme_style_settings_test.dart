import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifelog/app/app.dart';
import 'package:lifelog/app/design_tokens.dart';
import 'package:lifelog/core/database/app_database.dart';
import 'package:lifelog/core/providers/database_provider.dart';
import 'package:lifelog/core/providers/settings_provider.dart';
import 'package:lifelog/core/providers/ticker_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// C-01 Settings: the new Theme style row, live switching and persistence.
class _PausedTicker extends IntervalTicker {
  _PausedTicker() {
    didChangeAppLifecycleState(AppLifecycleState.paused);
  }
}

Future<void> pumpUntil(WidgetTester tester, Finder finder, {int max = 40}) async {
  for (var i = 0; i < max; i++) {
    await tester.pump(const Duration(milliseconds: 40));
    if (finder.evaluate().isNotEmpty) return;
  }
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        intervalTickerProvider.overrideWith((ref) => _PausedTicker()),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> openSettings(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LifeLogApp(),
      ),
    );
    await pumpUntil(tester, find.byIcon(Icons.settings_outlined));
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await pumpUntil(tester, find.text('Theme style'));
    await settle(tester);
  }

  Finder styleDropdown() => find.byWidgetPredicate(
        (widget) => widget is DropdownButton<AppThemeStyle>,
      );

  Finder warmItem() => find.byWidgetPredicate(
        (widget) =>
            widget is DropdownMenuItem<AppThemeStyle> &&
            widget.value == AppThemeStyle.warm,
      );

  testWidgets('Theme style row defaults to Classic and keeps ThemeMode intact',
      (tester) async {
    await openSettings(tester);

    expect(find.text('Theme style'), findsOneWidget);
    expect(find.text('Classic'), findsOneWidget);
    expect(find.byType(DropdownButton<AppThemeStyle>), findsOneWidget);
    expect(find.byType(DropdownButton<ThemeMode>), findsOneWidget);
    expect(
      tester.widget<DropdownButton<AppThemeStyle>>(styleDropdown()).value,
      AppThemeStyle.classic,
    );
    expect(
      AppDesignTokens.of(tester.element(find.text('Theme style'))).style,
      AppThemeStyle.classic,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('selecting Warm orange switches the live theme and persists it',
      (tester) async {
    await openSettings(tester);

    await tester.tap(styleDropdown());
    await settle(tester);
    expect(warmItem(), findsWidgets);
    await tester.tap(warmItem().last);
    await settle(tester);

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme!.colorScheme.primary, const Color(0xFFB95720));
    expect(app.themeMode, ThemeMode.system);
    expect(find.text('Warm orange'), findsWidgets);
    expect(
      (await SharedPreferences.getInstance()).getInt('settings.themeStyle'),
      AppThemeStyle.warm.index,
    );
    expect(
      await container.read(settingsProvider.future).then((s) => s.themeStyle),
      AppThemeStyle.warm,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('theme style is restored on a fresh container (restart)',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'settings.themeStyle': AppThemeStyle.warm.index,
    });
    final restarted = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        intervalTickerProvider.overrideWith((ref) => _PausedTicker()),
      ],
    );
    addTearDown(restarted.dispose);

    final settings = await restarted.read(settingsProvider.future);
    expect(settings.themeStyle, AppThemeStyle.warm);
    expect(settings.themeMode, ThemeMode.system);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: restarted,
        child: const LifeLogApp(),
      ),
    );
    await pumpUntil(tester, find.byType(NavigationBar));
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).theme!.colorScheme
          .primary,
      const Color(0xFFB95720),
    );
    expect(tester.takeException(), isNull);
  });
}
