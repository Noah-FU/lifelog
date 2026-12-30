import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifelog/core/database/app_database.dart';
import 'package:lifelog/core/utils/price_stats.dart';
import 'package:lifelog/data/repositories/price_repository.dart';
import 'package:lifelog/data/repositories/shopping_repository.dart';

final _now = DateTime.utc(2026, 12, 25, 3, 0);

void main() {
  late AppDatabase db;
  late PriceRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = PriceRepository(db);
  });
  tearDown(() => db.close());

  Future<String> newProduct([String name = 'Oat milk']) =>
      repository.createProduct(
        name: name,
        specification: '1L',
        now: _now,
      );

  Future<String> newRecord(
    String productId,
    int priceMinor,
    DateTime time, {
    String currency = 'USD',
    String specification = '',
  }) =>
      repository.addPriceRecord(
        productId: productId,
        priceMinor: priceMinor,
        currency: currency,
        recordTime: time,
        specification: specification,
        now: _now,
      );

  test('create / edit / soft-delete a product keeps history and references',
      () async {
    final id = await newProduct();
    expect((await repository.watchActiveProducts().first).single.name,
        'Oat milk');

    await repository.updateProduct(
      id: id,
      name: '  Barista Oat  ',
      brand: 'Oatly',
      specification: '1L',
      category: 'Food',
      now: _now.add(const Duration(minutes: 1)),
    );
    var product = await repository.findProduct(id);
    expect(product!.name, 'Barista Oat');
    expect(product.brand, 'Oatly');
    expect(product.deletedAt, isNull);

    final recordId = await newRecord(id, 2590, _now);
    // A shopping item referencing the product must survive the soft delete.
    final shopping = ShoppingRepository(db);
    final listId = await shopping.createList(name: 'Grocery', now: _now);
    await shopping.addItem(
      listId: listId,
      name: 'Oat milk',
      currency: 'USD',
      productId: id,
      now: _now,
    );
    expect(await repository.countShoppingReferences(id), 1);

    await repository.softDeleteProduct(id, now: _now.add(const Duration(minutes: 2)));
    expect(await repository.watchActiveProducts().first, isEmpty);
    product = await repository.findProduct(id);
    expect(product!.deletedAt, isNotNull);
    expect((await repository.watchPriceRecords(id).first).single.id, recordId);
    expect(await repository.countShoppingReferences(id), 1);
  });

  test('add / edit / delete price records recompute from raw rows', () async {
    final id = await newProduct();
    final first = await newRecord(id, 1000, DateTime.utc(2026, 12, 1, 10));
    final second = await newRecord(id, 1500, DateTime.utc(2026, 12, 3, 10));

    var records = await repository.watchPriceRecords(id).first;
    expect(records.length, 2);
    expect(records.first.id, second); // newest first
    expect(records.first.recordDate, '2026-12-03');

    final current = await repository.findPriceRecord(first);
    await repository.updatePriceRecord(
      current: current!,
      priceMinor: 1200,
      recordTime: DateTime.utc(2026, 12, 2, 10),
      specification: '500ml',
      now: _now.add(const Duration(minutes: 1)),
    );
    records = await repository.watchPriceRecords(id).first;
    expect(records.first.id, second);
    final edited = records.firstWhere((r) => r.id == first);
    expect(edited.priceMinor, 1200);
    expect(edited.recordDate, '2026-12-02');
    expect(edited.specificationSnapshot, '500ml');

    final stats = computePriceStats(
      records,
      product: (await repository.findProduct(id))!,
      currency: 'USD',
      specKey: '1L',
    );
    expect(stats.count, 1); // the 500ml snapshot is a separate group
    expect(stats.latestMinor, 1500);

    await repository.deletePriceRecord(second, now: _now.add(const Duration(minutes: 2)));
    expect((await repository.watchPriceRecords(id).first).single.id, first);
    expect((await repository.findProduct(id))!.updatedAt
        .isAfter(_now), isTrue); // touched on delete
  });

  test('home summaries expose latest price and same-currency change', () async {
    final id = await newProduct();
    await newRecord(id, 1000, DateTime.utc(2026, 12, 1, 10));
    await newRecord(id, 1250, DateTime.utc(2026, 12, 3, 10));
    await newRecord(id, 1300, DateTime.utc(2026, 12, 4, 10),
        currency: 'CNY');

    final summary = (await repository.watchHomeSummaries().first)[id]!;
    expect(summary.latestDate, '2026-12-04');
    expect(summary.latestMinor, 1300);
    expect(summary.currency, 'CNY');
    // The previous record is in another currency, so no comparison baseline.
    expect(summary.previousMinor, isNull);
    expect(summary.hasChange, isFalse);
  });

  test('linked price records keep their source and are not overwritten',
      () async {
    final id = await newProduct();
    final manual = await newRecord(id, 1000, DateTime.utc(2026, 12, 1, 10));
    expect((await repository.findPriceRecord(manual))!.sourceShoppingItemId,
        isNull);

    final shopping = ShoppingRepository(db);
    final listId = await shopping.createList(name: 'Grocery', now: _now);
    final itemId = await shopping.addItem(
      listId: listId,
      name: 'Oat milk',
      currency: 'USD',
      productId: id,
      actualUnitPriceMinor: 2590,
      now: _now,
    );
    await shopping.setItemDone(id: itemId, done: true, now: _now);
    final linkedId = await shopping.syncPriceFromItem(itemId, now: _now);
    expect(linkedId, isNotNull);
    expect((await repository.findPriceRecord(linkedId!))!.sourceShoppingItemId,
        itemId);
    expect((await repository.watchPriceRecords(id).first).length, 2);
    // The manual record is unchanged by the linkage.
    expect((await repository.findPriceRecord(manual))!.priceMinor, 1000);
  });
}
