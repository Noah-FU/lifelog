import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifelog/core/database/app_database.dart';
import 'package:lifelog/core/utils/event_stats.dart';
import 'package:lifelog/data/repositories/event_repository.dart';

void main() {
  late AppDatabase db;
  late EventRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = EventRepository(db);
  });
  tearDown(() => db.close());

  test('recordNow persists the current time and a note', () async {
    final id = await repository.createEvent(name: 'Drink water');
    final before = DateTime.now().toUtc();
    await repository.recordNow(id, note: 'after lunch');

    final records = await repository.watchRecords(id).first;
    expect(records.length, 1);
    expect(records.single.note, 'after lunch');
    expect(records.single.recordTime.isBefore(before.add(const Duration(seconds: 2))), isTrue);
    expect(records.single.createdAt, isA<DateTime>());
  });

  test('backfill / edit recompute last record, ordering and statistics',
      () async {
    final id = await repository.createEvent(name: 'Water');
    final now = DateTime.now().toUtc();
    await repository.addRecord(
      eventId: id,
      time: now.subtract(const Duration(days: 3)),
    );
    await repository.addRecord(
      eventId: id,
      time: now.subtract(const Duration(days: 1)),
      note: 'backfilled',
    );

    var records = await repository.recordsAscending(id);
    expect(records.length, 2);
    expect(
      computeEventStats(records.map((r) => r.recordTime)).averageInterval,
      const Duration(days: 2),
    );

    // Editing the older record to a newer time changes the last record.
    await repository.updateRecord(
      current: records.first,
      time: now.subtract(const Duration(hours: 1)),
      note: 'edited',
    );
    records = await repository.recordsAscending(id);
    expect(records.last.note, 'edited');
    expect((await repository.watchLastRecordTimes().first)[id],
        records.last.recordTime);
    expect(records.first.note, 'backfilled');
  });

  test('deleting the newest record falls back; editing an event keeps history',
      () async {
    final id = await repository.createEvent(name: 'Water');
    final now = DateTime.now().toUtc();
    final older = now.subtract(const Duration(days: 2));
    final newer = now.subtract(const Duration(hours: 1));
    await repository.addRecord(eventId: id, time: older);
    await repository.addRecord(eventId: id, time: newer);

    await repository.updateEvent(
      id: id,
      name: 'Drink water',
      icon: 'coffee',
      color: '#E8873C',
    );
    expect((await repository.findEvent(id))?.name, 'Drink water');
    expect((await repository.watchRecords(id).first).length, 2);

    final newest = (await repository.recordsAscending(id)).last;
    await repository.deleteRecord(newest.id);
    // UTC epoch milliseconds are the storage unit (microseconds truncated).
    expect((await repository.watchLastRecordTimes().first)[id]!.millisecondsSinceEpoch,
        older.millisecondsSinceEpoch);
    expect((await repository.watchRecords(id).first).single.recordTime.millisecondsSinceEpoch,
        older.millisecondsSinceEpoch);
  });
}
