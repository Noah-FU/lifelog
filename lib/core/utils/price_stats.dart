import '../database/app_database.dart';

/// Empty string identifies the "default specification" group. Keeping the
/// group key language-independent means switching UI language never reshuffles
/// statistics; the localized label is applied only when rendering (PRD §6.4).
const String kDefaultSpecKey = '';

/// Chart time ranges (PRD §6.5).
enum PriceRange { days30, months3, months6, year1, all }

int priceRangeDays(PriceRange range) => switch (range) {
      PriceRange.days30 => 30,
      PriceRange.months3 => 90,
      PriceRange.months6 => 180,
      PriceRange.year1 => 365,
      PriceRange.all => 0,
    };

/// Group key of one price record (PRD §6.4 / §10.3 / §12.3):
/// record's specification snapshot wins, then the product's default spec,
/// then the default group. Different specs are never mixed in statistics.
String priceSpecKeyOf(PriceRecord record, Product product) {
  final snapshot = record.specificationSnapshot.trim();
  if (snapshot.isNotEmpty) return snapshot;
  final specification = (product.specification ?? '').trim();
  return specification.isEmpty ? kDefaultSpecKey : specification;
}

/// Distinct specification groups present in [records], default group first,
/// remaining groups alphabetically so the selector is stable.
List<String> priceSpecKeysOf(Iterable<PriceRecord> records, Product product) {
  final keys = <String>{
    for (final record in records) priceSpecKeyOf(record, product),
  }.toList();
  keys.sort((a, b) {
    if (a == kDefaultSpecKey) return -1;
    if (b == kDefaultSpecKey) return 1;
    return a.toLowerCase().compareTo(b.toLowerCase());
  });
  return keys;
}

/// Price statistics for ONE specification group and ONE currency (PRD §6.5).
/// Amounts are integer minor units; everything is recomputed from raw records.
class PriceStats {
  const PriceStats({
    required this.count,
    required this.latestMinor,
    required this.highestMinor,
    required this.lowestMinor,
    required this.averageMinor,
    required this.changeMinor,
    required this.changePercent,
    required this.latestDate,
    required this.mismatchedCurrencyCount,
    required this.series,
  });

  final int count;
  final int? latestMinor;
  final int? highestMinor;
  final int? lowestMinor;
  final int? averageMinor;
  final int? changeMinor;
  final double? changePercent;
  final String? latestDate;

  /// Records in the same spec group but another currency: reported, never
  /// added or compared (PRD §10.3).
  final int mismatchedCurrencyCount;

  /// Ascending by (record_date, record_time, id); feeds the chart and list.
  final List<PriceRecord> series;

  static const empty = PriceStats(
    count: 0,
    latestMinor: null,
    highestMinor: null,
    lowestMinor: null,
    averageMinor: null,
    changeMinor: null,
    changePercent: null,
    latestDate: null,
    mismatchedCurrencyCount: 0,
    series: <PriceRecord>[],
  );

  bool get isEmpty => count == 0;

  /// PRD §10.3: with only one record, show the price but no change value.
  bool get hasChange => count >= 2 && changeMinor != null;
}

int _compareDesc(PriceRecord a, PriceRecord b) {
  final date = b.recordDate.compareTo(a.recordDate);
  if (date != 0) return date;
  final time = b.recordTime.compareTo(a.recordTime);
  return time != 0 ? time : b.id.compareTo(a.id);
}

int _compareAsc(PriceRecord a, PriceRecord b) => -_compareDesc(a, b);

/// When [specKey] is omitted, the product's own default specification group
/// is used (a record without a snapshot inherits the product specification).
PriceStats computePriceStats(
  Iterable<PriceRecord> records, {
  required Product product,
  required String currency,
  String? specKey,
}) {
  final specification = (product.specification ?? '').trim();
  final group = specKey ?? (specification.isEmpty ? kDefaultSpecKey : specification);
  final inSpec = records
      .where((r) => priceSpecKeyOf(r, product) == group)
      .toList();
  final matching =
      inSpec.where((r) => r.currency == currency).toList()..sort(_compareDesc);
  final mismatched = inSpec.length - matching.length;

  if (matching.isEmpty) {
    return PriceStats(
      count: 0,
      latestMinor: null,
      highestMinor: null,
      lowestMinor: null,
      averageMinor: null,
      changeMinor: null,
      changePercent: null,
      latestDate: null,
      mismatchedCurrencyCount: mismatched,
      series: const <PriceRecord>[],
    );
  }

  var highest = matching.first.priceMinor;
  var lowest = matching.first.priceMinor;
  var sum = 0;
  for (final record in matching) {
    final price = record.priceMinor;
    if (price > highest) highest = price;
    if (price < lowest) lowest = price;
    sum += price;
  }
  final latest = matching.first.priceMinor;
  final previous = matching.length >= 2 ? matching[1].priceMinor : null;
  final change = previous == null ? null : latest - previous;
  final percent = (previous == null || previous == 0)
      ? null
      : (latest - previous) / previous * 100;

  return PriceStats(
    count: matching.length,
    latestMinor: latest,
    highestMinor: highest,
    lowestMinor: lowest,
    averageMinor: (sum / matching.length).round(),
    changeMinor: change,
    changePercent: percent,
    latestDate: matching.first.recordDate,
    mismatchedCurrencyCount: mismatched,
    series: matching..sort(_compareAsc),
  );
}

/// Applies the selected chart range to an ascending series. Uses the absolute
/// [recordTime] instant so a timezone change never moves a point (PRD §6.5).
List<PriceRecord> filterByPriceRange(
  List<PriceRecord> series,
  PriceRange range, {
  DateTime? now,
}) {
  final days = priceRangeDays(range);
  if (days == 0) return series;
  final cutoff = (now ?? DateTime.now())
      .toUtc()
      .subtract(Duration(days: days));
  return series.where((r) => !r.recordTime.isBefore(cutoff)).toList();
}

/// Latest price + change for the P-01 home card (PRD §6.2).
class ProductPriceSummary {
  const ProductPriceSummary({
    required this.latestMinor,
    required this.latestDate,
    required this.currency,
    this.previousMinor,
  });

  final int latestMinor;
  final String latestDate;

  /// Currency is displayed explicitly; a different-currency previous record
  /// is never used as a comparison baseline (PRD §6.4 / §10.3).
  final String currency;
  final int? previousMinor;

  int? get changeMinor =>
      previousMinor == null ? null : latestMinor - previousMinor!;

  double? get changePercent =>
      (previousMinor == null || previousMinor == 0)
          ? null
          : (latestMinor - previousMinor!) / previousMinor! * 100;

  bool get hasChange => previousMinor != null;
}
