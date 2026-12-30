import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'price_dao.g.dart';

@DriftAccessor(tables: [Products, PriceRecords])
class PriceDao extends DatabaseAccessor<AppDatabase> with _$PriceDaoMixin {
  PriceDao(super.attachedDatabase);

  Stream<List<Product>> watchActiveProducts() =>
      (select(products)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([
              (t) => OrderingTerm.desc(t.updatedAt),
              (t) => OrderingTerm.desc(t.id),
            ]))
          .watch();

  Stream<Product?> watchProduct(String id) => (select(products)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .watchSingleOrNull();

  Future<Product?> findProduct(String id) =>
      (select(products)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// All price records ordered per product, newest first. Grouped in the
  /// repository for the P-01 "latest price + change" cards (PRD §6.2).
  Stream<List<PriceRecord>> watchAllPriceRecords() =>
      (select(priceRecords)
            ..orderBy([
              (t) => OrderingTerm.asc(t.productId),
              (t) => OrderingTerm.desc(t.recordDate),
              (t) => OrderingTerm.desc(t.recordTime),
              (t) => OrderingTerm.desc(t.id),
            ]))
          .watch();

  Stream<List<PriceRecord>> watchPriceRecords(String productId) =>
      (select(priceRecords)
            ..where((t) => t.productId.equals(productId))
            ..orderBy([
              (t) => OrderingTerm.desc(t.recordDate),
              (t) => OrderingTerm.desc(t.recordTime),
              (t) => OrderingTerm.desc(t.id),
            ]))
          .watch();

  Future<PriceRecord?> findPriceRecord(String id) =>
      (select(priceRecords)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<PriceRecord?> findBySourceShoppingItem(String sourceItemId) =>
      (select(priceRecords)
            ..where((t) => t.sourceShoppingItemId.equals(sourceItemId)))
          .getSingleOrNull();

  Future<int> insertProduct(ProductsCompanion entry) =>
      into(products).insert(entry);

  Future<bool> updateProduct(Product entry) => update(products).replace(entry);

  Future<int> updateProductFields(String id, ProductsCompanion entry) =>
      (update(products)..where((t) => t.id.equals(id))).write(entry);

  /// Price record changes bump the product's updated_at, so P-01 surfaces
  /// products with recent price activity first (PRD §6.2).
  Future<int> touchProduct(String id, DateTime now) =>
      (update(products)..where((t) => t.id.equals(id)))
          .write(ProductsCompanion(updatedAt: Value(now)));

  /// Soft deletion keeps the profile for shopping-item references and its
  /// price history intact (PRD §6.3 / §10.4).
  Future<int> softDeleteProduct(String id, DateTime now) =>
      (update(products)..where((t) => t.id.equals(id))).write(
        ProductsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );

  Future<int> insertPriceRecord(PriceRecordsCompanion entry) =>
      into(priceRecords).insert(entry);

  Future<bool> updatePriceRecord(PriceRecord entry) =>
      update(priceRecords).replace(entry);

  Future<int> deletePriceRecord(String id) =>
      (delete(priceRecords)..where((t) => t.id.equals(id))).go();
}
