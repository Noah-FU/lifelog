import 'package:decimal/decimal.dart';

import '../database/app_database.dart';
import 'money.dart';

/// Aggregated item counts for one shopping list (PRD §5.2 / §5.4).
class ShoppingListCounts {
  const ShoppingListCounts({required this.total, required this.done});

  final int total;
  final int done;

  int get toBuy => total - done;

  /// 0.0 .. 1.0; an empty list has no progress.
  double get progress => total == 0 ? 0 : done / total;
}

/// Money and progress summary of a list's items (PRD §5.4).
/// All amounts are integer minor units in the single [currency] used for
/// calculation; items in other currencies are reported, never mixed in.
class ShoppingStats {
  const ShoppingStats({
    required this.total,
    required this.done,
    required this.toBuy,
    required this.estimatedTotalMinor,
    required this.actualTotalMinor,
    required this.mismatchedCurrencyCount,
  });

  final int total;
  final int done;
  final int toBuy;
  final int estimatedTotalMinor;
  final int actualTotalMinor;
  final int mismatchedCurrencyCount;

  double get progress => total == 0 ? 0 : done / total;
}

Decimal quantityOf(ShoppingItem item) =>
    Decimal.tryParse(item.quantity) ?? Decimal.one;

/// Recomputed from the raw item list on every change (never accumulated).
///
/// - Estimated total: every item with an estimated unit price, x quantity.
/// - Actual spend: only Done items with an actual unit price, x quantity.
/// - Items without a price are ignored; prices are unit prices (§5.4).
ShoppingStats computeShoppingStats(
  Iterable<ShoppingItem> items, {
  required String currency,
}) {
  var total = 0;
  var done = 0;
  var estimated = 0;
  var actual = 0;
  var mismatched = 0;

  for (final item in items) {
    total++;
    final isDone = item.status == 'done';
    if (isDone) done++;
    if (item.currency != currency) {
      mismatched++;
      continue;
    }
    final quantity = quantityOf(item);
    final estimatedPrice = item.estimatedUnitPriceMinor;
    if (estimatedPrice != null) {
      estimated += Money.multiplyUnitPrice(estimatedPrice, quantity);
    }
    final actualPrice = item.actualUnitPriceMinor;
    if (isDone && actualPrice != null) {
      actual += Money.multiplyUnitPrice(actualPrice, quantity);
    }
  }

  return ShoppingStats(
    total: total,
    done: done,
    toBuy: total - done,
    estimatedTotalMinor: estimated,
    actualTotalMinor: actual,
    mismatchedCurrencyCount: mismatched,
  );
}
