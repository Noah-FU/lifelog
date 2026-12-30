import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifelog/core/database/app_database.dart';
import 'package:lifelog/core/utils/id.dart';
import 'package:lifelog/core/utils/shopping_stats.dart';
import 'package:lifelog/data/repositories/shopping_repository.dart';

final _now = DateTime.utc(2026, 12, 25, 3, 0);

void main() {
  late AppDatabase db;
  late ShoppingRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = ShoppingRepository(db);
  });
  tearDown(() => db.close());

  Future<String> newList([String name = 'Weekly Grocery']) =>
      repository.createList(name: name, now: _now);

  test('create / edit / archive / restore / delete a list', () async {
    final id = await newList();
    expect((await repository.watchActiveLists().first).single.name,
        'Weekly Grocery');

    await repository.updateList(
        id: id, name: '  Household  ', description: 'note', now: _now);
    var list = await repository.findList(id);
    expect(list!.name, 'Household');
    expect(list.description, 'note');

    await repository.archiveList(id, now: _now);
    expect(await repository.watchActiveLists().first, isEmpty);
    expect((await repository.watchArchivedLists().first).single.status,
        'archived');
    expect((await repository.watchArchivedLists().first).single.archivedAt,
        isNotNull);

    await repository.restoreList(id, now: _now);
    list = await repository.findList(id);
    expect(list!.status, 'active');
    expect(list.archivedAt, isNull);

    await repository.deleteList(id);
    expect(await repository.findList(id), isNull);
  });

  test('deleting a list cascades items but keeps products and price history',
      () async {
    final productId = newId();
    await db.priceDao.insertProduct(
      ProductsCompanion.insert(
        id: productId,
        name: 'Oat milk',
        createdAt: _now,
        updatedAt: _now,
      ),
    );
    await db.priceDao.insertPriceRecord(
      PriceRecordsCompanion.insert(
        id: newId(),
        productId: productId,
        priceMinor: 2590,
        currency: 'USD',
        recordDate: '2026-12-25',
        recordTime: _now,
        createdAt: _now,
        updatedAt: _now,
      ),
    );
    final listId = await newList();
    final itemId = await repository.addItem(
      listId: listId,
      name: 'Oat milk',
      currency: 'USD',
      productId: productId,
      now: _now,
    );

    await repository.deleteList(listId);

    expect(await repository.findItem(itemId), isNull);
    expect(await db.priceDao.findProduct(productId), isNotNull);
    expect((await db.priceDao.watchPriceRecords(productId).first).length, 1);
  });

  test('item CRUD, Done toggle and live aggregate counts', () async {
    final listId = await newList();
    final id = await repository.addItem(
      listId: listId,
      name: 'Coffee',
      currency: 'USD',
      quantity: '2',
      estimatedUnitPriceMinor: 1500,
      now: _now,
    );

    var counts = (await repository.watchListCounts().first)[listId]!;
    expect(counts.total, 1);
    expect(counts.done, 0);

    final later = _now.add(const Duration(minutes: 1));
    await repository.updateItem(
      id: id,
      name: 'Ground coffee',
      quantity: '0.5',
      estimatedUnitPriceMinor: 2000,
      now: later,
    );
    var item = await repository.findItem(id);
    expect(item!.nameSnapshot, 'Ground coffee');
    expect(item.quantity, '0.5');

    await repository.setItemDone(id: id, done: true, now: later);
    item = await repository.findItem(id);
    expect(item!.status, 'done');
    expect(item.completedAt, isNotNull);
    counts = (await repository.watchListCounts().first)[listId]!;
    expect(counts.done, 1);

    await repository.setItemDone(id: id, done: false, now: later);
    item = await repository.findItem(id);
    expect(item!.status, 'to_buy');
    expect(item.completedAt, isNull);

    // Item changes bump the parent list for S-01 ordering.
    expect((await repository.findList(listId))!.updatedAt.isAfter(_now), isTrue);
    expect((await repository.findList(listId))!.updatedAt, later);

    await repository.deleteItem(id);
    expect(await repository.watchListCounts().first, isEmpty);
  });

  test('editing an item does not touch same-named items in another list',
      () async {
    final a = await newList('List A');
    final b = await newList('List B');
    final first = await repository.addItem(
        listId: a, name: 'Milk', currency: 'USD', now: _now);
    await repository.addItem(
        listId: b, name: 'Milk', currency: 'USD', now: _now);

    await repository.updateItem(
        id: first, name: 'Soy milk', quantity: '1', now: _now);

    expect((await repository.findItem(first))!.nameSnapshot, 'Soy milk');
    final other = (await repository.watchItems(b).first).single;
    expect(other.nameSnapshot, 'Milk');
  });

  test('stats recompute estimated total and actual spend', () async {
    final listId = await newList();
    final done = await repository.addItem(
      listId: listId,
      name: 'Rice',
      currency: 'USD',
      quantity: '2',
      estimatedUnitPriceMinor: 1000,
      actualUnitPriceMinor: 900,
      now: _now,
    );
    await repository.addItem(
      listId: listId,
      name: 'Eggs',
      currency: 'USD',
      estimatedUnitPriceMinor: 500,
      now: _now,
    );
    await repository.setItemDone(id: done, done: true, now: _now);

    final stats = computeShoppingStats(
      await repository.watchItems(listId).first,
      currency: 'USD',
    );
    expect(stats.estimatedTotalMinor, 2500);
    expect(stats.actualTotalMinor, 1800);
    expect(stats.done, 1);
    expect(stats.toBuy, 1);
  });

  test('price linkage is manual, idempotent and keeps snapshots', () async {
    final listId = await newList();
    final itemId = await repository.addItem(
      listId: listId,
      name: 'Coffee beans',
      currency: 'USD',
      quantity: '0.5',
      specification: '250g',
      unit: 'bag',
      actualUnitPriceMinor: 3800,
      now: _now,
    );

    // Not linked yet -> nothing to sync.
    expect(await repository.syncPriceFromItem(itemId, now: _now), isNull);

    final productId = await repository.createProductFromItem(itemId, now: _now);
    expect((await repository.findItem(itemId))!.productId, productId);
    final product = await db.priceDao.findProduct(productId);
    expect(product!.name, 'Coffee beans');
    expect(product.specification, '250g');
    expect(product.defaultUnit, 'bag');
    // Creating twice returns the same profile (no duplicate product).
    expect(await repository.createProductFromItem(itemId, now: _now),
        productId);

    // Not Done yet -> still nothing to sync (PRD §7.1 step 4-5).
    expect(await repository.syncPriceFromItem(itemId, now: _now), isNull);

    await repository.setItemDone(id: itemId, done: true, now: _now);
    final firstId = await repository.syncPriceFromItem(itemId, now: _now);
    expect(firstId, isNotNull);
    expect(await repository.hasLinkedPrice(itemId), isTrue);

    var records = await db.priceDao.watchPriceRecords(productId).first;
    expect(records.length, 1);
    expect(records.single.priceMinor, 3800);
    expect(records.single.sourceShoppingItemId, itemId);
    expect(records.single.specificationSnapshot, '250g');
    expect(records.single.quantity, '0.5');
    expect(records.single.recordDate, '2026-12-25');

    // Repeating the sync UPDATES rather than duplicating.
    await repository.updateItem(
      id: itemId,
      name: 'Coffee beans',
      productId: productId,
      quantity: '1',
      actualUnitPriceMinor: 4200,
      now: _now,
    );
    expect(await repository.syncPriceFromItem(itemId, now: _now), firstId);
    records = await db.priceDao.watchPriceRecords(productId).first;
    expect(records.length, 1);
    expect(records.single.priceMinor, 4200);

    // A manual price record (no source id) is never overwritten.
    await db.priceDao.insertPriceRecord(
      PriceRecordsCompanion.insert(
        id: newId(),
        productId: productId,
        priceMinor: 9999,
        currency: 'USD',
        recordDate: '2026-12-20',
        recordTime: _now,
        createdAt: _now,
        updatedAt: _now,
      ),
    );
    await repository.syncPriceFromItem(itemId, now: _now);
    records = await db.priceDao.watchPriceRecords(productId).first;
    expect(records.length, 2);
    expect(records.any((r) => r.priceMinor == 9999), isTrue);
  });
}
