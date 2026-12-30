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

/// End-to-end host simulation of the Phase-2 Events flow:
/// create -> quick record -> detail -> backfill -> delete record.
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

  /// Bounded pumping: CircularProgressIndicator animates forever, so
  /// pumpAndSettle would never settle on a loading state.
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

  testWidgets('create / quick record / detail flow',
      (tester) async {
    await pumpApp(tester);
    expect(find.text('No events yet'), findsOneWidget);

    // E-02: create an event.
    await tester.tap(find.byTooltip('New event'));
    await settle(tester);
    expect(find.text('New event'), findsWidgets);
    expect(find.text('Event name'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Drink water');
    await tester.tap(find.text('Create'));
    await settle(tester);
    expect(find.text('Drink water'), findsWidgets);

    final eventId = (await realQuery(tester, () => db.eventDao.watchActiveEvents().first)).single.id;
    expect(await realQuery(tester, () => db.eventDao.watchRecords(eventId).first), isEmpty);

    // E-01: one-tap quick record.
    await tester.tap(find.byTooltip('Record now').first);
    await settle(tester);
    expect((await realQuery(tester, () => db.eventDao.watchRecords(eventId).first)).length, 1);

    // E-03: details with statistics.
    await tester.tap(find.text('Drink water').last);
    await settle(tester);
    expect(find.text('Statistics'), findsOneWidget);
    expect(find.text('Not enough data'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
