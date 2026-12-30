enum IntervalUnit { justNow, minutes, hours, days }

/// Bucketed elapsed time used by PRD §4.2 interval display rules.
class TimeInterval {
  const TimeInterval(this.unit, this.value);

  final IntervalUnit unit;
  final int value;

  factory TimeInterval.from(Duration elapsed) {
    final seconds = elapsed.inSeconds < 0 ? 0 : elapsed.inSeconds;
    if (seconds < 60) return const TimeInterval(IntervalUnit.justNow, 0);
    if (seconds < 3600) {
      return TimeInterval(IntervalUnit.minutes, seconds ~/ 60);
    }
    if (seconds < 86400) {
      return TimeInterval(IntervalUnit.hours, seconds ~/ 3600);
    }
    return TimeInterval(IntervalUnit.days, seconds ~/ 86400);
  }
}

/// PRD §4.4: average of adjacent gaps in ascending record times.
Duration? averageInterval(List<DateTime> ascendingTimes) {
  if (ascendingTimes.length < 2) return null;
  var totalMicroseconds = 0;
  for (var i = 1; i < ascendingTimes.length; i++) {
    totalMicroseconds += ascendingTimes[i]
        .difference(ascendingTimes[i - 1])
        .inMicroseconds;
  }
  return Duration(microseconds: totalMicroseconds ~/ (ascendingTimes.length - 1));
}

/// Local calendar date key (YYYY-MM-DD) for statistics and grouping.
String localDateKey(DateTime time) {
  final local = time.toLocal();
  return '${local.year.toString().padLeft(4, '0')}-'
      '${local.month.toString().padLeft(2, '0')}-'
      '${local.day.toString().padLeft(2, '0')}';
}
