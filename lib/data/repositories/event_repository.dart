import 'package:drift/drift.dart' show Value;

import '../../core/database/app_database.dart';
import '../../core/utils/id.dart';

/// Data access boundary for the Events module (PRD §4).
class EventRepository {
  EventRepository(this._db);

  final AppDatabase _db;

  Stream<List<Event>> watchActiveEvents() => _db.eventDao.watchActiveEvents();

  Stream<Map<String, DateTime>> watchLastRecordTimes() =>
      _db.eventDao.watchLastRecordTimes();

  Stream<Event?> watchEvent(String id) => _db.eventDao.watchEvent(id);

  Future<Event?> findEvent(String id) => _db.eventDao.findEvent(id);

  Stream<List<EventRecord>> watchRecords(String eventId) =>
      _db.eventDao.watchRecords(eventId);

  Future<List<EventRecord>> recordsAscending(String eventId) =>
      _db.eventDao.recordsAscending(eventId);

  Future<EventRecord?> findRecord(String id) => _db.eventDao.findRecord(id);

  Future<String> createEvent({
    required String name,
    String icon = 'water_drop',
    String color = '#4F8EF7',
    String? description,
    int sortOrder = 0,
    DateTime? now,
  }) async {
    final at = (now ?? DateTime.now()).toUtc();
    final id = newId();
    await _db.eventDao.insertEvent(
      EventsCompanion.insert(
        id: id,
        name: name.trim(),
        icon: Value(icon),
        color: Value(color),
        description: Value(description),
        sortOrder: Value(sortOrder),
        createdAt: at,
        updatedAt: at,
      ),
    );
    return id;
  }

  /// Editing name/icon/color never touches historical records (PRD §4.3).
  Future<void> updateEvent({
    required String id,
    required String name,
    required String icon,
    required String color,
    String? description,
  }) {
    return _db.eventDao.updateEventFields(
      id,
      EventsCompanion(
        name: Value(name.trim()),
        icon: Value(icon),
        color: Value(color),
        description: Value(description),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> deleteEvent(String id) => _db.eventDao.hardDeleteEvent(id);

  /// PRD §4.2: one tap records the current device time.
  Future<String> recordNow(String eventId, {String? note}) =>
      addRecord(eventId: eventId, time: DateTime.now(), note: note);

  /// `time` is the actual occurrence time; `createdAt` stays separate (§4.5).
  Future<String> addRecord({
    required String eventId,
    required DateTime time,
    String? note,
    DateTime? now,
  }) async {
    final at = (now ?? DateTime.now()).toUtc();
    final id = newId();
    await _db.eventDao.insertRecord(
      EventRecordsCompanion.insert(
        id: id,
        eventId: eventId,
        recordTime: time.toUtc(),
        note: Value(note),
        createdAt: at,
        updatedAt: at,
      ),
    );
    return id;
  }

  Future<void> updateRecord({
    required EventRecord current,
    required DateTime time,
    String? note,
    DateTime? now,
  }) =>
      _db.eventDao.updateRecord(
        current.copyWith(
          recordTime: time.toUtc(),
          note: Value(note),
          updatedAt: (now ?? DateTime.now()).toUtc(),
        ),
      );

  Future<void> deleteRecord(String id) => _db.eventDao.deleteRecord(id);
}
