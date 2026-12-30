import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'event_dao.g.dart';

@DriftAccessor(tables: [Events, EventRecords])
class EventDao extends DatabaseAccessor<AppDatabase> with _$EventDaoMixin {
  EventDao(super.attachedDatabase);

  Stream<List<Event>> watchActiveEvents() =>
      (select(events)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([
              (t) => OrderingTerm.asc(t.sortOrder),
              (t) => OrderingTerm.asc(t.createdAt),
              (t) => OrderingTerm.asc(t.id),
            ]))
          .watch();

  Stream<Event?> watchEvent(String id) => (select(events)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .watchSingleOrNull();

  Future<Event?> findEvent(String id) => (select(events)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .getSingleOrNull();

  /// Most recent record instant per active event (PRD §4.2 / §10.1).
  /// The raw instant is returned as UTC; display converts to device local time.
  Stream<Map<String, DateTime>> watchLastRecordTimes() => customSelect(
        'SELECT r.event_id AS event_id, MAX(r.record_time) AS last_time '
        'FROM event_records r INNER JOIN events e ON e.id = r.event_id '
        'WHERE e.deleted_at IS NULL GROUP BY r.event_id',
        readsFrom: {events, eventRecords},
      ).watch().map(
        (rows) => <String, DateTime>{
          for (final row in rows)
            row.read<String>('event_id'):
                DateTime.fromMillisecondsSinceEpoch(
              row.read<int>('last_time'),
              isUtc: true,
            ),
        },
      );

  Stream<List<EventRecord>> watchRecords(String eventId) =>
      (select(eventRecords)
            ..where((t) => t.eventId.equals(eventId))
            ..orderBy([
              (t) => OrderingTerm.desc(t.recordTime),
              (t) => OrderingTerm.desc(t.id),
            ]))
          .watch();

  Future<List<EventRecord>> recordsAscending(String eventId) =>
      (select(eventRecords)
            ..where((t) => t.eventId.equals(eventId))
            ..orderBy([
              (t) => OrderingTerm.asc(t.recordTime),
              (t) => OrderingTerm.asc(t.id),
            ]))
          .get();

  Future<EventRecord?> findRecord(String id) => (select(eventRecords)
        ..where((t) => t.id.equals(id)))
      .getSingleOrNull();

  Future<int> insertEvent(EventsCompanion entry) => into(events).insert(entry);

  Future<bool> updateEvent(Event entry) => update(events).replace(entry);

  Future<int> updateEventFields(String id, EventsCompanion entry) =>
      (update(events)..where((t) => t.id.equals(id))).write(entry);

  Future<int> softDeleteEvent(String id, DateTime now) =>
      (update(events)..where((t) => t.id.equals(id))).write(
        EventsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );

  /// PRD §4.3: V1.0 may use confirmed permanent deletion. The FK
  /// `ON DELETE CASCADE` removes the event's history as well.
  Future<int> hardDeleteEvent(String id) =>
      (delete(events)..where((t) => t.id.equals(id))).go();

  Future<int> insertRecord(EventRecordsCompanion entry) =>
      into(eventRecords).insert(entry);

  Future<bool> updateRecord(EventRecord entry) =>
      update(eventRecords).replace(entry);

  Future<int> deleteRecord(String id) =>
      (delete(eventRecords)..where((t) => t.id.equals(id))).go();
}
