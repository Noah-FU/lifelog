import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifelog/core/database/app_database.dart';
import 'package:lifelog/core/utils/id.dart';

AppDatabase _memoryDb() => AppDatabase(NativeDatabase.memory());

void main() {
  test('events and records are stored in UTC and soft delete hides event',
      () async {
    final db = _memoryDb();
    addTearDown(db.close);
    final now = DateTime.utc(2026, 12, 25, 3, 0);
    final eventId = newId();

    await db.eventDao.insertEvent(
      EventsCompanion.insert(
        id: eventId,
        name: 'Drink water',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.eventDao.insertRecord(
      EventRecordsCompanion.insert(
        id: newId(),
        eventId: eventId,
        recordTime: now.add(const Duration(hours: 1)),
        createdAt: now,
        updatedAt: now,
      ),
    );

    expect((await db.eventDao.watchActiveEvents().first).length, 1);
    expect((await db.eventDao.watchRecords(eventId).first).single.recordTime,
        DateTime.utc(2026, 12, 25, 4, 0));

    await db.eventDao.softDeleteEvent(
        eventId, now.add(const Duration(hours: 2)));
    expect(await db.eventDao.watchActiveEvents().first, isEmpty);
    // Soft delete preserves historical records.
    expect((await db.eventDao.watchRecords(eventId).first).length, 1);
  });

  test('deleting shopping list cascades items but keeps products and prices',
      () async {
    final db = _memoryDb();
    addTearDown(db.close);
    final now = DateTime.utc(2026, 12, 25, 3, 0);
    final productId = newId();
    final priceId = newId();
    final listId = newId();
    final itemId = newId();

    await db.priceDao.insertProduct(
      ProductsCompanion.insert(
        id: productId,
        name: 'Oat milk',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.priceDao.insertPriceRecord(
      PriceRecordsCompanion.insert(
        id: priceId,
        productId: productId,
        priceMinor: 2590,
        currency: 'CNY',
        recordDate: '2026-12-25',
        recordTime: now,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.shoppingDao.insertList(
      ShoppingListsCompanion.insert(
        id: listId,
        name: 'Weekly Grocery',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.shoppingDao.insertItem(
      ShoppingItemsCompanion.insert(
        id: itemId,
        listId: listId,
        productId: Value(productId),
        nameSnapshot: 'Oat milk',
        currency: 'CNY',
        createdAt: now,
        updatedAt: now,
      ),
    );

    await db.shoppingDao.deleteList(listId);

    expect(await db.shoppingDao.findItem(itemId), isNull);
    expect(await db.priceDao.findProduct(productId), isNotNull);
    expect((await db.priceDao.watchPriceRecords(productId).first).single.id,
        priceId);
  });

  test('source_shopping_item_id is unique to prevent duplicate linkage',
      () async {
    final db = _memoryDb();
    addTearDown(db.close);
    final now = DateTime.utc(2026, 12, 25, 3, 0);
    final productId = newId();
    await db.priceDao.insertProduct(
      ProductsCompanion.insert(
        id: productId,
        name: 'Coffee',
        createdAt: now,
        updatedAt: now,
      ),
    );

    Future<void> insertLinked(String sourceId) =>
        db.priceDao.insertPriceRecord(
          PriceRecordsCompanion.insert(
            id: newId(),
            productId: productId,
            priceMinor: 3800,
            currency: 'USD',
            recordDate: '2026-12-25',
            recordTime: now,
            sourceShoppingItemId: Value(sourceId),
            createdAt: now,
            updatedAt: now,
          ),
        );

    await insertLinked('item_1');
    expect(insertLinked('item_1'), throwsA(isA<Exception>()));
  });

  test('data survives closing and reopening the local database file', () async {
    final dir = await Directory.systemTemp.createTemp('lifelog_db_test_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/lifelog.sqlite');
    final now = DateTime.utc(2026, 12, 25, 3, 0);
    final id = newId();

    final first = AppDatabase(NativeDatabase(file));
    await first.eventDao.insertEvent(
      EventsCompanion.insert(
        id: id,
        name: 'Water plants',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await first.close();

    final reopened = AppDatabase(NativeDatabase(file));
    addTearDown(reopened.close);
    final events = await reopened.eventDao.watchActiveEvents().first;
    expect(events.single.id, id);
    expect(events.single.name, 'Water plants');
  });
}
