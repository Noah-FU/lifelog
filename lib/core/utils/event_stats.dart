import 'time_interval.dart';

/// PRD §4.4: statistics are always recomputed from the raw record list,
/// never accumulated, so backfilling or editing a time recalculates them.
class EventStats {
  const EventStats({
    required this.today,
    required this.thisWeek,
    required this.thisMonth,
    required this.total,
    required this.averageInterval,
  });

  final int today;
  final int thisWeek;
  final int thisMonth;
  final int total;
  final Duration? averageInterval;
}

DateTime startOfLocalDay(DateTime time) {
  final local = time.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// ISO week starts on Monday.
DateTime startOfLocalWeek(DateTime time) {
  final day = startOfLocalDay(time);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}

DateTime startOfLocalMonth(DateTime time) {
  final day = startOfLocalDay(time);
  return DateTime(day.year, day.month);
}

EventStats computeEventStats(
  Iterable<DateTime> recordTimes, {
  DateTime? now,
}) {
  final reference = now ?? DateTime.now();
  final day = startOfLocalDay(reference);
  final week = startOfLocalWeek(reference);
  final month = startOfLocalMonth(reference);
  final sorted = recordTimes.toList()..sort();

  var today = 0;
  var thisWeek = 0;
  var thisMonth = 0;
  var total = 0;
  for (final time in sorted) {
    if (time.isAfter(reference)) continue;
    total++;
    if (!time.isBefore(day)) today++;
    if (!time.isBefore(week)) thisWeek++;
    if (!time.isBefore(month)) thisMonth++;
  }

  return EventStats(
    today: today,
    thisWeek: thisWeek,
    thisMonth: thisMonth,
    total: total,
    averageInterval: averageInterval(sorted),
  );
}
