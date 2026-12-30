import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:lifelog/core/database/app_database.dart';
import 'package:lifelog/core/utils/money.dart';
import 'package:lifelog/core/utils/price_stats.dart';
import 'package:lifelog/data/repositories/event_repository.dart';
import 'package:lifelog/data/repositories/price_repository.dart';
import 'package:lifelog/data/repositories/shopping_repository.dart';

/// Phase 5 regression suite: PRD §10 boundary rules, §7.1/§7.2 linkage and
/// data independence, and §12 acceptance criteria. Everything runs against a
/// fresh in-memory SQLite database so the rules are checked end-to-end at the
/// repository / DAO boundary rather than on pure helpers only.
final _now = DateTime.utc(2026, 12, 25, 3, 0);

AppDatabase _memoryDb() => AppDatabase(NativeDatabase.memory());

void main() {
  late AppDatabase db;
  late EventRepository events;
  late ShoppingRepository shopping;
  late PriceRepository prices;

  setUp(() {
    db = _memoryDb();
    events = EventRepository(db);
    shopping = ShoppingRepository(db);
    prices = PriceRepository(db);
  });
  tearDown(() => db.close());

  Future<String> newList([String name = 'Grocery']) =>
      shopping.createList(name: name, now: _now);

  Future<String> newProduct([String name = 'Oat milk']) =>
      prices.createProduct(name: name, specification: '1L', now: _now);

  group('§10.1 Events boundaries', () {
    test('same day / identical time records stay allowed and stably ordered',
        () async {
      final eventId = await events.createEvent(name: 'Drink water', now: _now);
      final sameInstant = DateTime.utc(2026, 12, 25, 8, 30);
      final ids = <String>[];
      for (var i = 0; i < 3; i++) {
        ids.add(await events.addRecord(
          eventId: eventId,
          time: sameInstant,
          note: 'tap $i',
          now: _now,
        ));
      }
      // A fourth record on the same calendar day, different time.
      ids.add(await events.addRecord(
        eventId: eventId,
        time: DateTime.utc(2026, 12, 25, 21, 0),
        note: 'evening',
        now: _now,
      ));

      final ascending = await events.recordsAscending(eventId);
      final descending = await events.watchRecords(eventId).first;
      expect(ascending.length, 4);
      expect(descending.length, 4);
      // Id is the deterministic tie-breaker for identical instants.
      expect(descending.map((r) => r.id).toList(),
          ascending.reversed.map((r) => r.id).toList());
      expect(ascending.first.note, isIn(['tap 0', 'tap 1', 'tap 2']));
      expect(descending.first.note, 'evening');
      // Re-querying gives the same order (no unstable shuffle).
      expect((await events.recordsAscending(eventId)).map((r) => r.id).toList(),
          ascending.map((r) => r.id).toList());
      expect((await events.watchLastRecordTimes().first)[eventId]!
          .millisecondsSinceEpoch,
          DateTime.utc(2026, 12, 25, 21, 0).millisecondsSinceEpoch);
    });

    test('absolute instants are UTC epoch ms; local date is only a snapshot',
        () async {
      final eventId = await events.createEvent(name: 'Walk', now: _now);
      final instant = DateTime.utc(2026, 12, 25, 16, 45);
      await events.addRecord(eventId: eventId, time: instant, now: _now);

      final stored = (await events.recordsAscending(eventId)).single;
      expect(stored.recordTime.isUtc, isTrue);
      expect(stored.recordTime.millisecondsSinceEpoch,
          instant.millisecondsSinceEpoch);
      // Reinterpreting the same instant in a different local offset must not
      // change the stored absolute value (§10.1 / §9.6).
      expect(
        DateTime.fromMillisecondsSinceEpoch(
          stored.recordTime.millisecondsSinceEpoch,
          isUtc: true,
        ).millisecondsSinceEpoch,
        instant.millisecondsSinceEpoch,
      );
      final productId = await newProduct();
      await prices.addPriceRecord(
        productId: productId,
        priceMinor: 1000,
        currency: 'USD',
        recordTime: instant,
        now: _now,
      );
      final record = (await prices.watchPriceRecords(productId).first).single;
      expect(record.recordDate, DateFormat('yyyy-MM-dd').format(instant.toLocal()));
      expect(record.recordTime.toUtc().millisecondsSinceEpoch,
          instant.millisecondsSinceEpoch);
    });
  });

  group('§10.2 / §7.2 Shopping boundaries and data independence', () {
    test('editing a Product never rewrites a completed item snapshot',
        () async {
      final productId = await prices.createProduct(
        name: 'Oat milk',
        imagePath: '/tmp/old.jpg',
        specification: '1L',
        now: _now,
      );
      final listId = await newList();
      final itemId = await shopping.addItem(
        listId: listId,
        name: 'Oat milk',
        currency: 'USD',
        productId: productId,
        specification: '1L',
        quantity: '2',
        unit: 'bottle',
        actualUnitPriceMinor: 2590,
        now: _now,
      );
      await shopping.setItemDone(id: itemId, done: true, now: _now);
      final before = (await shopping.findItem(itemId))!;

      await prices.updateProduct(
        id: productId,
        name: 'Barista Oat',
        imagePath: '/tmp/new.jpg',
        specification: '2L',
        now: _now.add(const Duration(minutes: 1)),
      );

      final after = (await shopping.findItem(itemId))!;
      expect(after.nameSnapshot, before.nameSnapshot);
      expect(after.specificationSnapshot, '1L');
      expect(after.quantity, '2');
      expect(after.unit, 'bottle');
      expect(after.actualUnitPriceMinor, 2590);
      expect(after.currency, 'USD');
      expect(after.completedAt, before.completedAt);

      // The linked price record also keeps the purchase-time spec snapshot.
      final linked = await shopping.syncPriceFromItem(itemId, now: _now);
      final record = (await prices.findPriceRecord(linked!))!;
      expect(record.specificationSnapshot, '1L');
      expect(record.quantity, '2');
    });

    test('archived lists stay readable, counts intact, and can be restored',
        () async {
      final listId = await newList();
      await shopping.addItem(
          listId: listId, name: 'Rice', currency: 'USD', now: _now);
      await shopping.archiveList(listId, now: _now);

      expect(await shopping.watchActiveLists().first, isEmpty);
      expect((await shopping.watchArchivedLists().first).single.id, listId);
      expect((await shopping.watchItems(listId).first).single.nameSnapshot,
          'Rice');
      expect((await shopping.watchListCounts().first)[listId]!.total, 1);
      expect((await shopping.findList(listId))!.archivedAt, isNotNull);

      await shopping.restoreList(listId, now: _now);
      expect((await shopping.watchActiveLists().first).single.status, 'active');
      expect((await shopping.watchItems(listId).first).length, 1);
    });

    test('deleting a list keeps the linked Product and its price record',
        () async {
      final productId = await newProduct();
      final listId = await newList();
      final itemId = await shopping.addItem(
        listId: listId,
        name: 'Oat milk',
        currency: 'USD',
        productId: productId,
        actualUnitPriceMinor: 2590,
        now: _now,
      );
      await shopping.setItemDone(id: itemId, done: true, now: _now);
      final linkedId = await shopping.syncPriceFromItem(itemId, now: _now);

      await shopping.deleteList(listId);

      expect(await shopping.findItem(itemId), isNull);
      expect(await prices.findProduct(productId), isNotNull);
      expect((await prices.findPriceRecord(linkedId!))!.priceMinor, 2590);
      expect((await prices.watchPriceRecords(productId).first).length, 1);
      // The summary stream still resolves the orphaned-but-valid history.
      expect((await prices.watchHomeSummaries().first)[productId]!.latestMinor,
          2590);
    });
  });

  group('§10.3 / §6.4 / §12.3 Prices boundaries', () {
    test('home change baseline stays in the same specification group',
        () async {
      final productId = await newProduct();
      // Newest overall is the 1L group; the immediately preceding GLOBAL row
      // belongs to 500ml and must NOT be used as its baseline.
      await prices.addPriceRecord(
        productId: productId,
        priceMinor: 1000,
        currency: 'USD',
        recordTime: DateTime.utc(2026, 12, 1, 10),
        specification: '1L',
        now: _now,
      );
      await prices.addPriceRecord(
        productId: productId,
        priceMinor: 1400,
        currency: 'USD',
        recordTime: DateTime.utc(2026, 12, 3, 10),
        specification: '500ml',
        now: _now,
      );
      await prices.addPriceRecord(
        productId: productId,
        priceMinor: 1200,
        currency: 'USD',
        recordTime: DateTime.utc(2026, 12, 4, 10),
        specification: '1L',
        now: _now,
      );

      final summary = (await prices.watchHomeSummaries().first)[productId]!;
      expect(summary.latestMinor, 1200); // newest of the whole product
      expect(summary.latestDate, '2026-12-04');
      expect(summary.previousMinor, 1000); // same spec, not 1400
      expect(summary.changeMinor, 200);
      expect(summary.hasChange, isTrue);
    });

    test('home change also refuses a different-currency baseline', () async {
      final productId = await newProduct();
      await prices.addPriceRecord(
        productId: productId,
        priceMinor: 900,
        currency: 'CNY',
        recordTime: DateTime.utc(2026, 12, 1, 10),
        now: _now,
      );
      await prices.addPriceRecord(
        productId: productId,
        priceMinor: 1300,
        currency: 'USD',
        recordTime: DateTime.utc(2026, 12, 2, 10),
        now: _now,
      );
      final summary = (await prices.watchHomeSummaries().first)[productId]!;
      expect(summary.latestMinor, 1300);
      expect(summary.currency, 'USD');
      expect(summary.previousMinor, isNull);
      expect(summary.hasChange, isFalse);
    });

    test('deleting the newest record makes Latest Price fall back', () async {
      final productId = await newProduct();
      await prices.addPriceRecord(
        productId: productId,
        priceMinor: 1000,
        currency: 'USD',
        recordTime: DateTime.utc(2026, 12, 1, 10),
        now: _now,
      );
      final newest = await prices.addPriceRecord(
        productId: productId,
        priceMinor: 1500,
        currency: 'USD',
        recordTime: DateTime.utc(2026, 12, 3, 10),
        now: _now,
      );
      expect((await prices.watchHomeSummaries().first)[productId]!.latestMinor,
          1500);

      await prices.deletePriceRecord(newest, now: _now);

      final summary = (await prices.watchHomeSummaries().first)[productId]!;
      expect(summary.latestMinor, 1000);
      expect(summary.latestDate, '2026-12-01');
      expect(summary.hasChange, isFalse);
      final stats = computePriceStats(
        await prices.watchPriceRecords(productId).first,
        product: (await prices.findProduct(productId))!,
        currency: 'USD',
      );
      expect(stats.count, 1);
      expect(stats.latestMinor, 1000);
      expect(stats.hasChange, isFalse);
    });

    test('multiple records on one day are kept with a stable order', () async {
      final productId = await newProduct();
      // Build instants from a LOCAL calendar day so recordDate is guaranteed
      // to be the same day regardless of the test machine's timezone.
      final localNoon = DateTime(2026, 12, 10, 12);
      final morning = localNoon.toUtc();
      final afternoon = localNoon.add(const Duration(hours: 3)).toUtc();
      final ids = <String>[];
      for (var i = 0; i < 4; i++) {
        ids.add(await prices.addPriceRecord(
          productId: productId,
          priceMinor: 1000 + i * 100,
          currency: 'USD',
          // Two pairs share the exact same instant; id breaks the tie.
          recordTime: i < 2 ? morning : afternoon,
          now: _now,
        ));
      }
      expect(ids.length, 4);
      final records = await prices.watchPriceRecords(productId).first;
      expect(records.length, 4);
      final localDay = DateFormat('yyyy-MM-dd').format(localNoon);
      expect(records.every((r) => r.recordDate == localDay), isTrue);
      final stats = computePriceStats(
        records,
        product: (await prices.findProduct(productId))!,
        currency: 'USD',
      );
      expect(stats.series.length, 4);
      expect(stats.count, 4);
      expect(stats.highestMinor, 1300);
      expect(stats.lowestMinor, 1000);
      expect(stats.averageMinor, 1150);
      expect(stats.series.map((r) => r.id).toList(),
          records.reversed.map((r) => r.id).toList());
    });

    test('zero price is valid but never confused with a missing price',
        () async {
      final productId = await newProduct();
      await prices.addPriceRecord(
        productId: productId,
        priceMinor: 0,
        currency: 'USD',
        recordTime: DateTime.utc(2026, 12, 1, 10),
        now: _now,
      );
      final stats = computePriceStats(
        await prices.watchPriceRecords(productId).first,
        product: (await prices.findProduct(productId))!,
        currency: 'USD',
      );
      expect(stats.latestMinor, 0);
      expect(stats.isEmpty, isFalse);
      expect(stats.hasChange, isFalse);
      expect(Money.formatMinor(0, 'USD'), isNot(''));
      expect(
        computePriceStats(
          const <PriceRecord>[],
          product: (await prices.findProduct(productId))!,
          currency: 'USD',
        ).latestMinor,
        isNull,
      );
    });
  });

  group('§7.1 Linkage idempotency across state changes', () {
    test('un-done then re-done does not create a second price record',
        () async {
      final productId = await newProduct();
      final listId = await newList();
      final itemId = await shopping.addItem(
        listId: listId,
        name: 'Oat milk',
        currency: 'USD',
        productId: productId,
        actualUnitPriceMinor: 2590,
        now: _now,
      );
      await shopping.setItemDone(id: itemId, done: true, now: _now);
      final first = await shopping.syncPriceFromItem(itemId, now: _now);

      await shopping.setItemDone(id: itemId, done: false, now: _now);
      // Cancelling Done is non-destructive: the confirmed price history stays.
      expect(await shopping.hasLinkedPrice(itemId), isTrue);
      expect((await prices.watchPriceRecords(productId).first).length, 1);

      await shopping.setItemDone(id: itemId, done: true, now: _now);
      expect(await shopping.syncPriceFromItem(itemId, now: _now), first);
      final records = await prices.watchPriceRecords(productId).first;
      expect(records.length, 1);
      expect(records.single.sourceShoppingItemId, itemId);
    });
  });
}
