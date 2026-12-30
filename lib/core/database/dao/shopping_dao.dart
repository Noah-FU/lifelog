import 'package:drift/drift.dart';

import '../../utils/shopping_stats.dart';
import '../app_database.dart';
import '../tables.dart';

part 'shopping_dao.g.dart';

@DriftAccessor(tables: [ShoppingLists, ShoppingItems])
class ShoppingDao extends DatabaseAccessor<AppDatabase> with _$ShoppingDaoMixin {
  ShoppingDao(super.attachedDatabase);

  Stream<List<ShoppingList>> watchActiveLists() =>
      (select(shoppingLists)
            ..where((t) => t.status.equals('active'))
            ..orderBy([
              (t) => OrderingTerm.desc(t.updatedAt),
              (t) => OrderingTerm.desc(t.id),
            ]))
          .watch();

  Stream<List<ShoppingList>> watchArchivedLists() =>
      (select(shoppingLists)
            ..where((t) => t.status.equals('archived'))
            ..orderBy([
              (t) => OrderingTerm.desc(t.updatedAt),
              (t) => OrderingTerm.desc(t.id),
            ]))
          .watch();

  Stream<ShoppingList?> watchList(String id) =>
      (select(shoppingLists)..where((t) => t.id.equals(id)))
          .watchSingleOrNull();

  Future<ShoppingList?> findList(String id) =>
      (select(shoppingLists)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// Item totals / Done counts per list, used by S-01 (PRD §5.2).
  /// A stream so the home page updates as soon as any item changes.
  Stream<Map<String, ShoppingListCounts>> watchListCounts() => customSelect(
        'SELECT i.list_id AS list_id, COUNT(*) AS total, '
        "SUM(CASE WHEN i.status = 'done' THEN 1 ELSE 0 END) AS done "
        'FROM shopping_items i GROUP BY i.list_id',
        readsFrom: {shoppingItems},
      ).watch().map(
        (rows) => <String, ShoppingListCounts>{
          for (final row in rows)
            row.read<String>('list_id'): ShoppingListCounts(
              total: row.read<int>('total'),
              done: row.read<int>('done'),
            ),
        },
      );

  Stream<List<ShoppingItem>> watchItems(String listId) =>
      (select(shoppingItems)
            ..where((t) => t.listId.equals(listId))
            ..orderBy([
              (t) => OrderingTerm.asc(t.createdAt),
              (t) => OrderingTerm.asc(t.id),
            ]))
          .watch();

  Future<ShoppingItem?> findItem(String id) =>
      (select(shoppingItems)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// Number of shopping items referencing a product, shown in the P-03
  /// delete confirmation (PRD §6.3: state how references are handled).
  Future<int> countItemsByProduct(String productId) async {
    final rows = await customSelect(
      'SELECT COUNT(*) AS c FROM shopping_items WHERE product_id = ?',
      variables: [Variable.withString(productId)],
      readsFrom: {shoppingItems},
    ).get();
    return rows.first.read<int>('c');
  }

  Future<int> insertList(ShoppingListsCompanion entry) =>
      into(shoppingLists).insert(entry);

  Future<bool> updateList(ShoppingList entry) =>
      update(shoppingLists).replace(entry);

  Future<int> updateListFields(String id, ShoppingListsCompanion entry) =>
      (update(shoppingLists)..where((t) => t.id.equals(id))).write(entry);

  /// Item changes bump the parent list's updated_at (S-01 ordering, §5.2).
  Future<int> touchList(String id, DateTime now) =>
      (update(shoppingLists)..where((t) => t.id.equals(id)))
          .write(ShoppingListsCompanion(updatedAt: Value(now)));

  /// FK `ON DELETE CASCADE` removes the items only; Products and their
  /// PriceRecords are independent and stay intact (PRD §7.2).
  Future<int> deleteList(String id) =>
      (delete(shoppingLists)..where((t) => t.id.equals(id))).go();

  Future<int> insertItem(ShoppingItemsCompanion entry) =>
      into(shoppingItems).insert(entry);

  Future<bool> updateItem(ShoppingItem entry) =>
      update(shoppingItems).replace(entry);

  Future<int> updateItemFields(String id, ShoppingItemsCompanion entry) =>
      (update(shoppingItems)..where((t) => t.id.equals(id))).write(entry);

  Future<int> deleteItem(String id) =>
      (delete(shoppingItems)..where((t) => t.id.equals(id))).go();
}
