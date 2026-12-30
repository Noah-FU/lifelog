import 'package:flutter_test/flutter_test.dart';
import 'package:lifelog/core/database/app_database.dart';
import 'package:lifelog/core/utils/shopping_stats.dart';

final _now = DateTime.utc(2026, 12, 25, 3, 0);

ShoppingItem _item({
  required String id,
  String status = 'to_buy',
  String quantity = '1',
  String currency = 'USD',
  int? estimated,
  int? actual,
}) =>
    ShoppingItem(
      id: id,
      listId: 'list',
      nameSnapshot: 'Item $id',
      quantity: quantity,
      currency: currency,
      status: status,
      estimatedUnitPriceMinor: estimated,
      actualUnitPriceMinor: actual,
      createdAt: _now,
      updatedAt: _now,
    );

void main() {
  test('counts and progress are derived from raw items', () {
    final stats = computeShoppingStats(
      [
        _item(id: '1'),
        _item(id: '2', status: 'done'),
        _item(id: '3', status: 'done'),
      ],
      currency: 'USD',
    );
    expect(stats.total, 3);
    expect(stats.done, 2);
    expect(stats.toBuy, 1);
    expect(stats.progress, closeTo(2 / 3, 0.0001));
    expect(computeShoppingStats([], currency: 'USD').progress, 0);
  });

  test('unit price is multiplied by quantity; missing prices are ignored',
      () {
    final stats = computeShoppingStats(
      [
        _item(id: '1', quantity: '2', estimated: 2500), // 50.00
        _item(id: '2', status: 'done', quantity: '0.5', actual: 2000), // 10.00
        _item(id: '3', status: 'done', actual: 1000), // 10.00
        _item(id: '4', status: 'done'), // no price
      ],
      currency: 'USD',
    );
    expect(stats.estimatedTotalMinor, 5000);
    expect(stats.actualTotalMinor, 2000);
  });

  test('actual spend only includes Done items, estimated includes all', () {
    final stats = computeShoppingStats(
      [
        _item(id: '1', estimated: 100, actual: 9999),
        _item(id: '2', status: 'done', estimated: 200, actual: 300),
      ],
      currency: 'USD',
    );
    expect(stats.estimatedTotalMinor, 300);
    expect(stats.actualTotalMinor, 300);
  });

  test('different currencies are reported but never mixed into totals', () {
    final stats = computeShoppingStats(
      [
        _item(id: '1', estimated: 1000),
        _item(id: '2', currency: 'EUR', estimated: 9000, actual: 8000),
      ],
      currency: 'USD',
    );
    expect(stats.estimatedTotalMinor, 1000);
    expect(stats.actualTotalMinor, 0);
    expect(stats.mismatchedCurrencyCount, 1);
    expect(stats.total, 2);
  });

  test('invalid quantity text falls back to one', () {
    expect(quantityOf(_item(id: '1', quantity: 'not-a-number')).toString(), '1');
    final counts = ShoppingListCounts(total: 5, done: 2);
    expect(counts.toBuy, 3);
    expect(counts.progress, 0.4);
    expect(const ShoppingListCounts(total: 0, done: 0).progress, 0);
  });
}
