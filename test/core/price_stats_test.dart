import 'package:flutter_test/flutter_test.dart';
import 'package:lifelog/core/database/app_database.dart';
import 'package:lifelog/core/utils/price_stats.dart';

final _product = Product(
  id: 'p1',
  name: 'Oat milk',
  specification: '1L',
  createdAt: DateTime.utc(2026, 1, 1),
  updatedAt: DateTime.utc(2026, 1, 1),
);

final _now = DateTime.utc(2026, 12, 25, 3, 0);

PriceRecord _record(
  String id,
  int priceMinor,
  String date, {
  DateTime? time,
  String spec = '',
  String currency = 'USD',
}) {
  final at = time ?? DateTime.utc(2026, 12, int.parse(date.split('-')[2]), 10);
  return PriceRecord(
    id: id,
    productId: 'p1',
    priceMinor: priceMinor,
    currency: currency,
    recordDate: date,
    recordTime: at,
    specificationSnapshot: spec,
    createdAt: at,
    updatedAt: at,
  );
}

void main() {
  group('specification grouping (PRD §6.4 / §10.3)', () {
    test('snapshot wins over product default, empty falls back to default', () {
      expect(priceSpecKeyOf(_record('a', 100, '2026-12-01', spec: '500ml'), _product),
          '500ml');
      expect(priceSpecKeyOf(_record('b', 100, '2026-12-01'), _product), '1L');
      final plain = Product(
        id: 'p2',
        name: 'Plain',
        createdAt: _now,
        updatedAt: _now,
      );
      expect(priceSpecKeyOf(_record('c', 100, '2026-12-01'), plain),
          kDefaultSpecKey);
    });

    test('groups are stable with the default group first', () {
      final keys = priceSpecKeysOf(
        [
          _record('a', 100, '2026-12-01', spec: '500ml'),
          _record('b', 200, '2026-12-02', spec: '1kg'),
          _record('c', 300, '2026-12-03'),
        ],
        _product,
      );
      expect(keys, ['1kg', '1L', '500ml']);
    });
  });

  group('computePriceStats', () {
    test('latest / highest / lowest / average and ascending series', () {
      final stats = computePriceStats(
        [
          _record('a', 1000, '2026-12-01'),
          _record('b', 1500, '2026-12-03'),
          _record('c', 500, '2026-12-02'),
        ],
        product: _product,
        currency: 'USD',
      );
      expect(stats.count, 3);
      expect(stats.latestMinor, 1500);
      expect(stats.latestDate, '2026-12-03');
      expect(stats.highestMinor, 1500);
      expect(stats.lowestMinor, 500);
      expect(stats.averageMinor, 1000);
      expect(stats.series.map((r) => r.recordDate),
          ['2026-12-01', '2026-12-02', '2026-12-03']);
    });

    test('a single record shows the price but no change', () {
      final stats = computePriceStats(
        [_record('a', 1000, '2026-12-01')],
        product: _product,
        currency: 'USD',
      );
      expect(stats.latestMinor, 1000);
      expect(stats.hasChange, isFalse);
      expect(stats.changeMinor, isNull);
      expect(stats.changePercent, isNull);
    });

    test('change is latest minus previous with a percentage', () {
      final stats = computePriceStats(
        [
          _record('a', 1000, '2026-12-01'),
          _record('b', 1250, '2026-12-02'),
        ],
        product: _product,
        currency: 'USD',
      );
      expect(stats.changeMinor, 250);
      expect(stats.changePercent, closeTo(25, 0.001));
      expect(stats.hasChange, isTrue);
    });

    test('zero previous price avoids a division by zero', () {
      final stats = computePriceStats(
        [
          _record('a', 0, '2026-12-01'),
          _record('b', 300, '2026-12-02'),
        ],
        product: _product,
        currency: 'USD',
      );
      expect(stats.changeMinor, 300);
      expect(stats.changePercent, isNull);
    });

    test('deleting the latest record falls back to the previous one', () {
      final records = [
        _record('a', 1000, '2026-12-01'),
        _record('b', 1500, '2026-12-02'),
        _record('c', 2000, '2026-12-03'),
      ];
      final before = computePriceStats(records,
          product: _product, currency: 'USD');
      final after = computePriceStats(
        records.where((r) => r.id != 'c'),
        product: _product,
        currency: 'USD',
      );
      expect(before.latestMinor, 2000);
      expect(after.latestMinor, 1500);
      expect(after.latestDate, '2026-12-02');
    });

    test('different currencies are reported but never compared', () {
      final stats = computePriceStats(
        [
          _record('a', 1000, '2026-12-01'),
          _record('b', 9999, '2026-12-02', currency: 'CNY'),
          _record('c', 1200, '2026-12-03'),
        ],
        product: _product,
        currency: 'USD',
      );
      expect(stats.count, 2);
      expect(stats.latestMinor, 1200);
      expect(stats.changeMinor, 200);
      expect(stats.mismatchedCurrencyCount, 1);
      expect(stats.series.every((r) => r.currency == 'USD'), isTrue);
    });

    test('different specifications are never mixed', () {
      final stats = computePriceStats(
        [
          _record('a', 1000, '2026-12-01', spec: '1L'),
          _record('b', 5000, '2026-12-02', spec: '500ml'),
          _record('c', 1200, '2026-12-03', spec: '1L'),
        ],
        product: _product,
        currency: 'USD',
        specKey: '1L',
      );
      expect(stats.count, 2);
      expect(stats.highestMinor, 1200);
      expect(stats.averageMinor, 1100);
      expect(stats.mismatchedCurrencyCount, 0);
    });

    test('no matching records yields an empty result', () {
      final stats = computePriceStats(
        [_record('a', 1000, '2026-12-01', spec: '500ml')],
        product: _product,
        currency: 'USD',
        specKey: '1L',
      );
      expect(stats.isEmpty, isTrue);
      expect(stats.latestMinor, isNull);
      expect(stats.series, isEmpty);
    });
  });

  group('filterByPriceRange', () {
    List<PriceRecord> series() => [
          _record('a', 1000, '2026-01-01',
              time: DateTime.utc(2026, 1, 1, 10)),
          _record('b', 1100, '2026-06-01',
              time: DateTime.utc(2026, 6, 1, 10)),
          _record('c', 1200, '2026-12-01',
              time: DateTime.utc(2026, 12, 1, 10)),
        ];

    test('All keeps every point in ascending order', () {
      final result = filterByPriceRange(series(), PriceRange.all, now: _now);
      expect(result.length, 3);
      expect(result.first.recordDate, '2026-01-01');
    });

    test('30 days / 1 year filter by the absolute record instant', () {
      expect(
        filterByPriceRange(series(), PriceRange.days30, now: _now).length,
        1,
      );
      expect(
        filterByPriceRange(series(), PriceRange.year1, now: _now).length,
        3,
      );
    });
  });

  test('home summary change is null without a same-currency previous record',
      () {
    const summary = ProductPriceSummary(
      latestMinor: 1200,
      latestDate: '2026-12-03',
      currency: 'USD',
      previousMinor: 1000,
    );
    expect(summary.changeMinor, 200);
    expect(summary.changePercent, closeTo(20, 0.001));
    expect(summary.hasChange, isTrue);
    const single = ProductPriceSummary(
      latestMinor: 1200,
      latestDate: '2026-12-03',
      currency: 'USD',
    );
    expect(single.hasChange, isFalse);
    expect(single.changeMinor, isNull);
  });
}
