import 'package:drift/native.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifelog/app/app.dart';
import 'package:lifelog/core/database/app_database.dart';
import 'package:lifelog/core/providers/database_provider.dart';
import 'package:lifelog/core/providers/ticker_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PausedTicker extends IntervalTicker {
  _PausedTicker() {
    didChangeAppLifecycleState(AppLifecycleState.paused);
  }
}

/// End-to-end host simulation of the Phase-4 Prices flow:
/// create product -> add price records -> live statistics / chart / history.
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

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LifeLogApp(),
      ),
    );
    await settle(tester);
  }

  Future<List<T>> realQuery<T>(
    WidgetTester tester,
    Future<List<T>> Function() query,
  ) async {
    final result = await tester.runAsync<List<T>>(query);
    return result ?? <T>[];
  }

  testWidgets('create product / add price records / live stats and chart',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await pumpApp(tester);

    await tester.tap(find.text('Prices').first);
    await settle(tester);
    expect(find.text('No products yet'), findsOneWidget);

    // P-03: create a product.
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    expect(find.text('Product name'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Oat milk');
    await tester.tap(find.text('Create'));
    await settle(tester);
    expect(find.text('Oat milk'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5)); // dismiss SnackBar
    await settle(tester);

    final productId =
        (await realQuery(tester, () => db.priceDao.watchActiveProducts().first))
            .single
            .id;

    // P-02: detail with empty statistics, chart and history.
    await tester.tap(find.text('Oat milk'));
    await settle(tester);
    expect(find.text('No price records yet'), findsOneWidget);
    expect(find.text('Price statistics'), findsOneWidget);
    expect(find.text('Price trend'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);

    // P-04: first price record.
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    expect(find.text('Price'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, '4.50');
    await tester.tap(find.text('Save'));
    await settle(tester);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);

    expect(await realQuery(
        tester, () => db.priceDao.watchPriceRecords(productId).first), hasLength(1));
    expect(find.textContaining('4.50'), findsWidgets);

    // P-04: second price record -> change value + real line chart.
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, '5.00');
    await tester.tap(find.text('Save'));
    await settle(tester);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);

    final records = await realQuery(
        tester, () => db.priceDao.watchPriceRecords(productId).first);
    expect(records.length, 2);
    expect(records.map((r) => r.priceMinor).toList()..sort(),
        [450, 500]);
    expect(find.text('Price change'), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
