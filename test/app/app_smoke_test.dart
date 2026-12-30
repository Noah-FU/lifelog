import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifelog/app/app.dart';
import 'package:lifelog/core/database/app_database.dart';
import 'package:lifelog/core/l10n/app_strings.dart';
import 'package:lifelog/core/providers/database_provider.dart';
import 'package:lifelog/core/providers/settings_provider.dart';
import 'package:lifelog/core/providers/ticker_provider.dart';
import 'package:lifelog/core/utils/id.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Host-machine "simulator": pumps the real widget tree with an in-memory
/// SQLite database, so startup, navigation, routing and rendering are
/// exercised without an Android device or emulator.
///
/// Avoid pumpAndSettle(): IntervalTicker schedules a periodic 1-minute timer,
/// which would keep requesting frames until pumpAndSettle times out.
/// The ticker is also replaced in tests so no pending timer survives a test.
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

/// flutter_test renders with a placeholder "Ahem" font, so load the real
/// Roboto + MaterialIcons fonts from the local Flutter SDK before capturing
/// screenshots. Skipped automatically when the SDK path is unavailable.
String _fontDir() {
  final root = Platform.environment['FLUTTER_ROOT'];
  final cache = root != null
      ? '$root/bin/cache/artifacts/material_fonts'
      : 'F:/AndroidDev/flutter/bin/cache/artifacts/material_fonts';
  return cache;
}

Future<ByteData> _fontBytes(String name) async {
  final bytes = await File('${_fontDir()}/$name').readAsBytes();
  return ByteData.sublistView(Uint8List.fromList(bytes));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ProviderContainer container;

  setUpAll(() async {
    final dir = Directory(_fontDir());
    if (!dir.existsSync()) return;
    final text = FontLoader('Roboto')
      ..addFont(_fontBytes('roboto-regular.ttf'))
      ..addFont(_fontBytes('roboto-bold.ttf'));
    await text.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(_fontBytes('materialicons-regular.otf'));
    await icons.load();
  });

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

  Future<void> launch(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LifeLogApp(),
      ),
    );
    await pumpUntil(tester, find.text('Events'));
  }

  final now = DateTime.utc(2026, 12, 25, 3, 0);

  Future<void> seedAllModules() async {
    await db.eventDao.insertEvent(
      EventsCompanion.insert(
        id: newId(),
        name: 'Drink water',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.shoppingDao.insertList(
      ShoppingListsCompanion.insert(
        id: newId(),
        name: 'Weekly Grocery',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.priceDao.insertProduct(
      ProductsCompanion.insert(
        id: newId(),
        name: 'Oat milk',
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  testWidgets('boots into Events tab with navigation shell and empty state',
      (tester) async {
    await launch(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(3));
    expect(find.text('No events yet'), findsOneWidget);
    expect(
      find.text('Create your first event to start logging moments.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await expectLater(
      find.byType(LifeLogApp),
      matchesGoldenFile('goldens/01_events_empty.png'),
    );
  });

  testWidgets('switching bottom tabs renders each module', (tester) async {
    await launch(tester);

    await tester.tap(find.text('Shopping').first);
    await pumpUntil(tester, find.text('No shopping lists yet'));
    expect(find.text('Shopping'), findsWidgets);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(LifeLogApp),
      matchesGoldenFile('goldens/02_shopping_empty.png'),
    );

    await tester.tap(find.text('Prices').first);
    await pumpUntil(tester, find.text('No products yet'));
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(LifeLogApp),
      matchesGoldenFile('goldens/03_prices_empty.png'),
    );

    await tester.tap(find.text('Events').first);
    await pumpUntil(tester, find.text('No events yet'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('real database rows render on all three tabs', (tester) async {
    await seedAllModules();
    await launch(tester);

    await pumpUntil(tester, find.text('Drink water'));
    expect(find.text('No events yet'), findsNothing);
    await expectLater(
      find.byType(LifeLogApp),
      matchesGoldenFile('goldens/04_events_with_data.png'),
    );

    await tester.tap(find.text('Shopping').first);
    await pumpUntil(tester, find.text('Weekly Grocery'));
    expect(find.text('No shopping lists yet'), findsNothing);

    await tester.tap(find.text('Prices').first);
    await pumpUntil(tester, find.text('Oat milk'));
    expect(find.text('No products yet'), findsNothing);

    expect(tester.takeException(), isNull);
  });

  testWidgets('settings route opens and language/theme switch at runtime',
      (tester) async {
    await launch(tester);

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await pumpUntil(tester, find.text('Language'));
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Local storage'), findsOneWidget);
    expect(find.text('All data stays on this device and works offline.'),
        findsOneWidget);
    await expectLater(
      find.byType(LifeLogApp),
      matchesGoldenFile('goldens/05_settings.png'),
    );

    // Wait for the async settings notifier to finish its first build.
    await container.read(settingsProvider.future);
    await container
        .read(settingsProvider.notifier)
        .setLanguage(AppLanguage.zh);
    await pumpUntil(tester, find.text('设置'));
    expect(find.text('语言'), findsOneWidget);
    expect(find.text('事件', skipOffstage: false), findsWidgets);

    await container
        .read(settingsProvider.notifier)
        .setThemeMode(ThemeMode.dark);
    await tester.pump(const Duration(milliseconds: 40));
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('shopping home and list detail render real progress',
      (tester) async {
    final listId = newId();
    await db.shoppingDao.insertList(
      ShoppingListsCompanion.insert(
        id: listId,
        name: 'Weekly Grocery',
        description: const Value('This week'),
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.shoppingDao.insertItem(
      ShoppingItemsCompanion.insert(
        id: newId(),
        listId: listId,
        nameSnapshot: 'Coffee',
        quantity: const Value('2'),
        currency: 'USD',
        estimatedUnitPriceMinor: const Value(1500),
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.shoppingDao.insertItem(
      ShoppingItemsCompanion.insert(
        id: newId(),
        listId: listId,
        nameSnapshot: 'Oat milk',
        currency: 'USD',
        status: const Value('done'),
        actualUnitPriceMinor: const Value(2590),
        completedAt: Value(now),
        createdAt: now.add(const Duration(minutes: 1)),
        updatedAt: now.add(const Duration(minutes: 1)),
      ),
    );

    await launch(tester);
    await tester.tap(find.text('Shopping').first);
    await pumpUntil(tester, find.text('Weekly Grocery'));
    expect(find.text('1'), findsWidgets);
    await expectLater(
      find.byType(LifeLogApp),
      matchesGoldenFile('goldens/06_shopping_with_data.png'),
    );

    await tester.tap(find.text('Weekly Grocery'));
    await pumpUntil(tester, find.text('Progress'));
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('Coffee'), findsOneWidget);
    expect(find.text('Oat milk'), findsOneWidget);
    await expectLater(
      find.byType(LifeLogApp),
      matchesGoldenFile('goldens/07_list_detail.png'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('prices home and product detail render real price data',
      (tester) async {
    // A taller viewport shows the statistics card, chart and history together.
    tester.view.physicalSize = const Size(1080, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final productId = newId();
    await db.priceDao.insertProduct(
      ProductsCompanion.insert(
        id: productId,
        name: 'Oat milk',
        brand: const Value('Oatly'),
        specification: const Value('1L'),
        createdAt: now,
        updatedAt: now,
      ),
    );
    for (final entry in [
      (450, '2026-12-01', DateTime.utc(2026, 12, 1, 10)),
      (500, '2026-12-10', DateTime.utc(2026, 12, 10, 10)),
      (480, '2026-12-20', DateTime.utc(2026, 12, 20, 10)),
    ]) {
      await db.priceDao.insertPriceRecord(
        PriceRecordsCompanion.insert(
          id: newId(),
          productId: productId,
          priceMinor: entry.$1,
          currency: 'USD',
          recordDate: entry.$2,
          recordTime: entry.$3,
          store: const Value('Costco'),
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    await launch(tester);
    await tester.tap(find.text('Prices').first);
    await pumpUntil(tester, find.text('Oat milk'));
    expect(find.text('No products yet'), findsNothing);
    expect(find.text('Oatly · 1L'), findsOneWidget);
    await expectLater(
      find.byType(LifeLogApp),
      matchesGoldenFile('goldens/08_prices_with_data.png'),
    );

    await tester.tap(find.text('Oat milk'));
    await pumpUntil(tester, find.text('Price statistics'));
    expect(find.text('Price trend'), findsOneWidget);
    expect(find.text('Price statistics'), findsOneWidget);
    await expectLater(
      find.byType(LifeLogApp),
      matchesGoldenFile('goldens/09_product_detail.png'),
    );
    expect(tester.takeException(), isNull);
  });
}
