import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/data_providers.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/utils/event_stats.dart';

/// Event plus its most recent occurrence, used by the E-01 list.
class EventHomeItem {
  const EventHomeItem({required this.event, this.lastRecordTime});

  final Event event;
  final DateTime? lastRecordTime;
}

final eventLastRecordTimesProvider = StreamProvider<Map<String, DateTime>>(
  (ref) => ref.watch(eventRepositoryProvider).watchLastRecordTimes(),
);

/// PRD §4.2 rule 6: stable ordering by most recent record (desc), with
/// never-recorded events last, ordered by sort_order / created_at / id.
final eventHomeItemsProvider = Provider<AsyncValue<List<EventHomeItem>>>((ref) {
  final last = ref.watch(eventLastRecordTimesProvider).valueOrNull ??
      const <String, DateTime>{};
  return ref.watch(activeEventsProvider).whenData((events) {
    final items = events
        .map((e) => EventHomeItem(event: e, lastRecordTime: last[e.id]))
        .toList();
    items.sort((a, b) {
      final at = a.lastRecordTime;
      final bt = b.lastRecordTime;
      if (at == null && bt == null) {
        final order = a.event.sortOrder.compareTo(b.event.sortOrder);
        if (order != 0) return order;
        final created = a.event.createdAt.compareTo(b.event.createdAt);
        return created != 0 ? created : a.event.id.compareTo(b.event.id);
      }
      if (at == null) return 1;
      if (bt == null) return -1;
      final recent = bt.compareTo(at);
      return recent != 0 ? recent : a.event.id.compareTo(b.event.id);
    });
    return items;
  });
});

final eventDetailProvider = StreamProvider.family<Event?, String>(
  (ref, id) => ref.watch(eventRepositoryProvider).watchEvent(id),
);

final eventRecordsProvider = StreamProvider.family<List<EventRecord>, String>(
  (ref, id) => ref.watch(eventRepositoryProvider).watchRecords(id),
);

final eventStatsProvider = Provider.family<AsyncValue<EventStats>, String>(
  (ref, id) => ref.watch(eventRecordsProvider(id)).whenData(
        (records) => computeEventStats(records.map((r) => r.recordTime)),
      ),
);
