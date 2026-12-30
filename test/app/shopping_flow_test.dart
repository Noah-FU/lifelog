import 'package:drift/native.dart';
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

/// End-to-end host simulation of the Phase-3 Shopping flow:
/// create list -> add item -> mark Done -> progress and counts update.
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

  /// Bounded pumping: progress indicators animate forever.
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

  /// Drift query streams use real async timers; run them outside fake async.
  Future<List<T>> realQuery<T>(
    WidgetTester tester,
    Future<List<T>> Function() query,
  ) async {
    final result = await tester.runAsync<List<T>>(query);
    return result ?? <T>[];
  }

  testWidgets('create list / add item / mark Done / live progress',
      (tester) async {
    // A tall viewport keeps the whole S-04 form on screen without scrolling.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await pumpApp(tester);
    await tester.tap(find.text('Shopping').first);
    await settle(tester);
    expect(find.text('No shopping lists yet'), findsOneWidget);

    // S-03: create a list -> lands on S-02 detail.
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    expect(find.text('List name'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Weekly Grocery');
    await tester.tap(find.text('Create'));
    await settle(tester);
    expect(find.text('No items yet'), findsOneWidget);
    // Let the "List saved" SnackBar dismiss before tapping the FAB again.
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);

    final listId =
        (await realQuery(tester, () => db.shoppingDao.watchActiveLists().first))
            .single
            .id;

    // S-04: add an item with quantity and estimated unit price.
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    expect(find.text('Item name'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Coffee');
    await tester.tap(find.text('Create'));
    await settle(tester);

    expect(find.text('Coffee'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    final items = await realQuery(
      tester,
      () => db.shoppingDao.watchItems(listId).first,
    );
    expect(items.length, 1);
    expect(items.single.status, 'to_buy');
    expect(find.text('0 / 1'), findsOneWidget);

    // S-02: toggle Done via the checkbox, then verify live progress.
    await tester.tap(find.byType(Checkbox));
    await settle(tester);
    expect(find.text('1 / 1'), findsOneWidget);
    expect(find.text('Done'), findsWidgets);
    final updated = await realQuery(
      tester,
      () => db.shoppingDao.watchItems(listId).first,
    );
    expect(updated.single.status, 'done');
    expect(updated.single.completedAt, isNotNull);

    expect(tester.takeException(), isNull);
  });
}
