import 'package:flutter_test/flutter_test.dart';
import 'package:lifelog/core/l10n/app_strings.dart';
import 'package:lifelog/core/utils/time_interval.dart';

void main() {
  group('TimeInterval', () {
    test('buckets elapsed time per PRD §4.2', () {
      const en = AppStrings(AppLanguage.en);
      expect(
        en.formatInterval(TimeInterval.from(const Duration(seconds: 30))),
        'Just now',
      );
      expect(
        en.formatInterval(TimeInterval.from(const Duration(minutes: 35))),
        '35 minutes ago',
      );
      expect(
        en.formatInterval(TimeInterval.from(const Duration(hours: 5))),
        '5 hours ago',
      );
      expect(
        en.formatInterval(TimeInterval.from(const Duration(days: 90))),
        '90 days ago',
      );
    });

    test('supports Chinese labels', () {
      const zh = AppStrings(AppLanguage.zh);
      expect(
        zh.formatInterval(TimeInterval.from(const Duration(minutes: 35))),
        '35 分钟前',
      );
    });

    test('computes average adjacent interval only with 2+ records', () {
      final base = DateTime.utc(2026, 12, 1);
      expect(averageInterval([base]), isNull);
      expect(
        averageInterval([base, base.add(const Duration(days: 2))]),
        const Duration(days: 2),
      );
      expect(
        averageInterval([
          base,
          base.add(const Duration(days: 2)),
          base.add(const Duration(days: 5)),
        ]),
        const Duration(days: 2, hours: 12),
      );
    });

    test('localDateKey uses zero-padded calendar date', () {
      expect(localDateKey(DateTime(2026, 1, 5, 23, 59)), '2026-01-05');
    });
  });
}
