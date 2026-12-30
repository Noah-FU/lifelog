import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifelog/core/database/app_database.dart';
import 'package:lifelog/core/utils/id.dart';

AppDatabase _memoryDb() => AppDatabase(NativeDatabase.memory());

Future<String> _insertEvent(AppDatabase db, DateTime now) async {
  final id = newId();
  await db.eventDao.insertEvent(
    EventsCompanion.insert(
      id: id,
      name: 'Drink water',
      createdAt: now,
      updatedAt: now,
    ),
  );
  return id;
}

Future<String> _insertRecord(
  AppDatabase db,
  String eventId,
  DateTime time, {
  String? note,
}) async {
  final id = newId();
  await db.eventDao.insertRecord(
    EventRecordsCompanion.insert(
      id: id,
      eventId: eventId,
      recordTime: time,
      note: Value(note),
      createdAt: DateTime.now().toUtc(),
      updatedAt: DateTime.now().toUtc(),
    ),
  );
  return id;
}

void main() {
  final now = DateTime.utc(2026, 12, 25, 3, 0);

  test('last record falls back to the previous one after deleting the newest',
      () async {
    final db = _memoryDb();
    addTearDown(db.close);
    final eventId = await _insertEvent(db, now);
    final older = now.subtract(const Duration(days: 2));
    final newer = now.subtract(const Duration(hours: 1));
    final olderId = await _insertRecord(db, eventId, older);
    final newerId = await _insertRecord(db, eventId, newer);

    expect((await db.eventDao.watchLastRecordTimes().first)[eventId], newer);

    await db.eventDao.deleteRecord(newerId);
    expect((await db.eventDao.watchLastRecordTimes().first)[eventId], older);
    expect((await db.eventDao.watchRecords(eventId).first).single.id, olderId);
  });

  test('editing a record time recalculates the last record and ordering',
      () async {
    final db = _memoryDb();
    addTearDown(db.close);
    final eventId = await _insertEvent(db, now);
    final firstId = await _insertRecord(
      db,
      eventId,
      now.subtract(const Duration(days: 5)),
    );
    await _insertRecord(
      db,
      eventId,
      now.subtract(const Duration(days: 3)),
      note: 'backfilled',
    );

    final record = await db.eventDao.findRecord(firstId);
    expect(record, isNotNull);
    await db.eventDao.updateRecord(
      record!.copyWith(recordTime: now.subtract(const Duration(hours: 1))),
    );

    expect(
      (await db.eventDao.watchLastRecordTimes().first)[eventId],
      now.subtract(const Duration(hours: 1)),
    );
    final ordered = await db.eventDao.recordsAscending(eventId);
    expect(ordered.first.note, 'backfilled');
    expect(ordered.last.id, firstId);
  });

  test('hard deleting an event cascades its records', () async {
    final db = _memoryDb();
    addTearDown(db.close);
    final eventId = await _insertEvent(db, now);
    await _insertRecord(db, eventId, now);

    await db.eventDao.hardDeleteEvent(eventId);

    expect(await db.eventDao.findEvent(eventId), isNull);
    expect(await db.eventDao.watchActiveEvents().first, isEmpty);
    expect(await db.eventDao.watchRecords(eventId).first, isEmpty);
    expect(await db.eventDao.watchLastRecordTimes().first, isEmpty);
  });

  test('watchEvent hides soft-deleted events', () async {
    final db = _memoryDb();
    addTearDown(db.close);
    final eventId = await _insertEvent(db, now);
    expect((await db.eventDao.watchEvent(eventId).first)?.name, 'Drink water');

    await db.eventDao.softDeleteEvent(eventId, now);
    expect(await db.eventDao.watchEvent(eventId).first, isNull);
  });
}
