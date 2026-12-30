import 'package:drift/drift.dart' show Value;
import 'package:intl/intl.dart';

import '../../core/database/app_database.dart';
import '../../core/utils/id.dart';
import '../../core/utils/price_stats.dart';

/// Data access boundary for the Prices module (PRD §6, §10.3, §7.2).
///
/// Product deletion is a SOFT delete: the profile disappears from the P-01
/// list but its price history and shopping-item references stay intact.
class PriceRepository {
  PriceRepository(this._db);

  final AppDatabase _db;

  // ---- Products (P-01 / P-03) ---------------------------------------------

  Stream<List<Product>> watchActiveProducts() =>
      _db.priceDao.watchActiveProducts();

  Stream<Product?> watchProduct(String id) => _db.priceDao.watchProduct(id);

  Future<Product?> findProduct(String id) => _db.priceDao.findProduct(id);

  /// Latest price + change per product for the P-01 cards. Records are already
  /// ordered newest-first per product by the DAO. The "latest price" is the
  /// newest record of the whole product (PRD §6.2), but the change baseline
  /// must stay inside the SAME specification group and currency (PRD §6.4,
  /// §10.3, §12.3: inconsistent specs / currencies must never be mixed).
  ///
  /// Within one product, a record with an empty specification snapshot
  /// inherits the product's default specification, so grouping by the trimmed
  /// snapshot is equivalent to `priceSpecKeyOf(record, product)` — and avoids
  /// a second products query on every price change.
  Stream<Map<String, ProductPriceSummary>> watchHomeSummaries() =>
      _db.priceDao.watchAllPriceRecords().map((all) {
        final result = <String, ProductPriceSummary>{};
        final grouped = <String, List<PriceRecord>>{};
        for (final record in all) {
          grouped.putIfAbsent(record.productId, () => <PriceRecord>[]).add(record);
        }
        for (final entry in grouped.entries) {
          final records = entry.value;
          final latest = records.first;
          final group = latest.specificationSnapshot.trim();
          final sameSpec = records
              .where((r) => r.specificationSnapshot.trim() == group)
              .toList();
          int? previous;
          if (sameSpec.length >= 2 &&
              sameSpec[1].currency == latest.currency) {
            previous = sameSpec[1].priceMinor;
          }
          result[entry.key] = ProductPriceSummary(
            latestMinor: latest.priceMinor,
            latestDate: latest.recordDate,
            currency: latest.currency,
            previousMinor: previous,
          );
        }
        return result;
      });

  Future<String> createProduct({
    required String name,
    String? brand,
    String? specification,
    String? category,
    String? defaultUnit,
    String? note,
    String? imagePath,
    DateTime? now,
  }) async {
    final at = (now ?? DateTime.now()).toUtc();
    final id = newId();
    await _db.priceDao.insertProduct(
      ProductsCompanion.insert(
        id: id,
        name: name.trim(),
        imagePath: Value(imagePath),
        brand: Value(brand),
        specification: Value(specification),
        category: Value(category),
        defaultUnit: Value(defaultUnit),
        note: Value(note),
        createdAt: at,
        updatedAt: at,
      ),
    );
    return id;
  }

  /// Editing basic product info never touches price history (PRD §6.3).
  Future<void> updateProduct({
    required String id,
    required String name,
    String? brand,
    String? specification,
    String? category,
    String? defaultUnit,
    String? note,
    String? imagePath,
    DateTime? now,
  }) =>
      _db.priceDao.updateProductFields(
        id,
        ProductsCompanion(
          name: Value(name.trim()),
          imagePath: Value(imagePath),
          brand: Value(brand),
          specification: Value(specification),
          category: Value(category),
          defaultUnit: Value(defaultUnit),
          note: Value(note),
          updatedAt: Value((now ?? DateTime.now()).toUtc()),
        ),
      );

  /// How many shopping items still reference this product, for the P-03
  /// confirmation dialog (PRD §6.3).
  Future<int> countShoppingReferences(String productId) =>
      _db.shoppingDao.countItemsByProduct(productId);

  Future<void> softDeleteProduct(String id, {DateTime? now}) =>
      _db.priceDao.softDeleteProduct(id, (now ?? DateTime.now()).toUtc());

  // ---- Price records (P-02 / P-04) ----------------------------------------

  Stream<List<PriceRecord>> watchPriceRecords(String productId) =>
      _db.priceDao.watchPriceRecords(productId);

  Future<PriceRecord?> findPriceRecord(String id) =>
      _db.priceDao.findPriceRecord(id);

  /// [recordDate] is a local calendar date (yyyy-MM-dd) and [recordTime] the
  /// absolute instant used for ordering / chart ranges (PRD §9.6).
  Future<String> addPriceRecord({
    required String productId,
    required int priceMinor,
    required String currency,
    required DateTime recordTime,
    String? store,
    String? quantity,
    String? specification,
    String? note,
    DateTime? now,
  }) async {
    final at = (now ?? DateTime.now()).toUtc();
    final id = newId();
    await _db.priceDao.insertPriceRecord(
      PriceRecordsCompanion.insert(
        id: id,
        productId: productId,
        priceMinor: priceMinor,
        currency: currency,
        recordDate: DateFormat('yyyy-MM-dd').format(recordTime.toLocal()),
        recordTime: recordTime,
        store: Value(store),
        quantity: Value(quantity),
        specificationSnapshot: Value(specification ?? ''),
        note: Value(note),
        createdAt: at,
        updatedAt: at,
      ),
    );
    await _db.priceDao.touchProduct(productId, at);
    return id;
  }

  /// Editing recomputes record_date from the chosen instant and keeps
  /// created_at / source linkage untouched (PRD §6.4 / §7.1).
  Future<void> updatePriceRecord({
    required PriceRecord current,
    required int priceMinor,
    required DateTime recordTime,
    String? store,
    String? quantity,
    String? specification,
    String? note,
    DateTime? now,
  }) async {
    await _db.priceDao.updatePriceRecord(
      current.copyWith(
        priceMinor: priceMinor,
        recordDate: DateFormat('yyyy-MM-dd').format(recordTime.toLocal()),
        recordTime: recordTime,
        store: Value(store),
        quantity: Value(quantity),
        specificationSnapshot: specification ?? '',
        note: Value(note),
        updatedAt: (now ?? DateTime.now()).toUtc(),
      ),
    );
    await _db.priceDao
        .touchProduct(current.productId, (now ?? DateTime.now()).toUtc());
  }

  /// Confirmed hard delete; statistics and chart recompute from the stream.
  Future<void> deletePriceRecord(
    String id, {
    DateTime? now,
  }) async {
    final record = await _db.priceDao.findPriceRecord(id);
    await _db.priceDao.deletePriceRecord(id);
    if (record != null) {
      await _db.priceDao
          .touchProduct(record.productId, (now ?? DateTime.now()).toUtc());
    }
  }
}
