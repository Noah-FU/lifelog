import 'package:flutter_test/flutter_test.dart';
import 'package:lifelog/core/utils/event_stats.dart';

void main() {
  test('no records and a single record have no average interval', () {
    final empty = computeEventStats(const <DateTime>[]);
    expect(empty.today, 0);
    expect(empty.thisWeek, 0);
    expect(empty.thisMonth, 0);
    expect(empty.total, 0);
    expect(empty.averageInterval, isNull);

    final single = computeEventStats([DateTime.now()]);
    expect(single.total, 1);
    expect(single.averageInterval, isNull);
  });

  test('counts follow the local calendar day, week and month', () {
    // Friday, local time; ISO week starts Monday 2026-12-21.
    final now = DateTime(2026, 12, 25, 16, 0);
    expect(startOfLocalWeek(now), DateTime(2026, 12, 21));
    expect(startOfLocalMonth(now), DateTime(2026, 12, 1));

    final stats = computeEventStats(
      [
        DateTime(2026, 12, 25, 10), // today / this week / this month
        DateTime(2026, 12, 22, 10), // this week / this month
        DateTime(2026, 12, 20, 10), // this month only (Sunday)
        DateTime(2026, 11, 30, 10), // last month
      ],
      now: now,
    );
    expect(stats.today, 1);
    expect(stats.thisWeek, 2);
    expect(stats.thisMonth, 3);
    expect(stats.total, 4);
    expect(stats.averageInterval, isNotNull);
  });

  test('average interval is recomputed from raw data after a backfill', () {
    final start = DateTime.now().subtract(const Duration(days: 30));
    final times = [start, start.add(const Duration(days: 10))];
    expect(computeEventStats(times, now: DateTime.now()).averageInterval,
        const Duration(days: 10));

    // Backfilling a record in between changes every adjacent gap.
    times.insert(1, start.add(const Duration(days: 2)));
    times.sort();
    expect(computeEventStats(times, now: DateTime.now()).averageInterval,
        const Duration(days: 5));
  });

  test('future occurrences are excluded from counts', () {
    final now = DateTime.now();
    final stats = computeEventStats(
      [now.add(const Duration(days: 1))],
      now: now,
    );
    expect(stats.total, 0);
    expect(stats.today, 0);
  });
}
