import 'package:drift/drift.dart' show Value;
import 'package:intl/intl.dart';

import '../../core/database/app_database.dart';
import '../../core/utils/id.dart';
import '../../core/utils/shopping_stats.dart';

/// Data access boundary for the Shopping module (PRD §5, §7, §10.2).
///
/// Linkage with Prices is deliberately manual and idempotent: a PriceRecord
/// created from a shopping item keeps [sourceShoppingItemId], so repeating the
/// sync updates the existing record instead of creating a duplicate.
class ShoppingRepository {
  ShoppingRepository(this._db);

  final AppDatabase _db;

  // ---- Lists (S-01 / S-03) -------------------------------------------------

  Stream<List<ShoppingList>> watchActiveLists() =>
      _db.shoppingDao.watchActiveLists();

  Stream<List<ShoppingList>> watchArchivedLists() =>
      _db.shoppingDao.watchArchivedLists();

  Stream<Map<String, ShoppingListCounts>> watchListCounts() =>
      _db.shoppingDao.watchListCounts();

  Stream<ShoppingList?> watchList(String id) => _db.shoppingDao.watchList(id);

  Future<ShoppingList?> findList(String id) => _db.shoppingDao.findList(id);

  Future<String> createList({
    required String name,
    String? description,
    DateTime? now,
  }) async {
    final at = (now ?? DateTime.now()).toUtc();
    final id = newId();
    await _db.shoppingDao.insertList(
      ShoppingListsCompanion.insert(
        id: id,
        name: name.trim(),
        description: Value(description),
        createdAt: at,
        updatedAt: at,
      ),
    );
    return id;
  }

  Future<void> updateList({
    required String id,
    required String name,
    String? description,
    DateTime? now,
  }) =>
      _db.shoppingDao.updateListFields(
        id,
        ShoppingListsCompanion(
          name: Value(name.trim()),
          description: Value(description),
          updatedAt: Value((now ?? DateTime.now()).toUtc()),
        ),
      );

  /// Archiving is reversible and never deletes items (PRD §5.3).
  Future<void> archiveList(String id, {DateTime? now}) {
    final at = (now ?? DateTime.now()).toUtc();
    return _db.shoppingDao.updateListFields(
      id,
      ShoppingListsCompanion(
        status: const Value('archived'),
        archivedAt: Value(at),
        updatedAt: Value(at),
      ),
    );
  }

  Future<void> restoreList(String id, {DateTime? now}) {
    final at = (now ?? DateTime.now()).toUtc();
    return _db.shoppingDao.updateListFields(
      id,
      ShoppingListsCompanion(
        status: const Value('active'),
        archivedAt: const Value(null),
        updatedAt: Value(at),
      ),
    );
  }

  /// Confirmed permanent deletion; the UI states the impact beforehand.
  Future<void> deleteList(String id) => _db.shoppingDao.deleteList(id);

  // ---- Items (S-02 / S-04) -------------------------------------------------

  Stream<List<ShoppingItem>> watchItems(String listId) =>
      _db.shoppingDao.watchItems(listId);

  Future<ShoppingItem?> findItem(String id) => _db.shoppingDao.findItem(id);

  Future<String> addItem({
    required String listId,
    required String name,
    required String currency,
    String? productId,
    String? specification,
    String quantity = '1',
    String? unit,
    int? estimatedUnitPriceMinor,
    int? actualUnitPriceMinor,
    String? note,
    DateTime? now,
  }) async {
    final at = (now ?? DateTime.now()).toUtc();
    final id = newId();
    await _db.shoppingDao.insertItem(
      ShoppingItemsCompanion.insert(
        id: id,
        listId: listId,
        productId: Value(productId),
        nameSnapshot: name.trim(),
        specificationSnapshot: Value(specification),
        quantity: Value(quantity),
        unit: Value(unit),
        estimatedUnitPriceMinor: Value(estimatedUnitPriceMinor),
        actualUnitPriceMinor: Value(actualUnitPriceMinor),
        currency: currency,
        note: Value(note),
        createdAt: at,
        updatedAt: at,
      ),
    );
    await _db.shoppingDao.touchList(listId, at);
    return id;
  }

  /// Editing one item never touches same-named items in other lists (§5.5):
  /// the row is identified by its own id and keeps its name snapshot.
  /// [productId] is explicit: passing null unlinks the product profile.
  Future<void> updateItem({
    required String id,
    required String name,
    String? productId,
    String? specification,
    required String quantity,
    String? unit,
    int? estimatedUnitPriceMinor,
    int? actualUnitPriceMinor,
    String? note,
    DateTime? now,
  }) async {
    final at = (now ?? DateTime.now()).toUtc();
    await _db.shoppingDao.updateItemFields(
      id,
      ShoppingItemsCompanion(
        productId: Value(productId),
        nameSnapshot: Value(name.trim()),
        specificationSnapshot: Value(specification),
        quantity: Value(quantity),
        unit: Value(unit),
        estimatedUnitPriceMinor: Value(estimatedUnitPriceMinor),
        actualUnitPriceMinor: Value(actualUnitPriceMinor),
        note: Value(note),
        updatedAt: Value(at),
      ),
    );
    final item = await _db.shoppingDao.findItem(id);
    if (item != null) await _db.shoppingDao.touchList(item.listId, at);
  }

  /// Toggles Done / To Buy, maintaining completed_at (§5.4).
  Future<void> setItemDone({
    required String id,
    required bool done,
    DateTime? now,
  }) async {
    final at = (now ?? DateTime.now()).toUtc();
    final current = await _db.shoppingDao.findItem(id);
    if (current == null) return;
    if ((current.status == 'done') == done) return;
    await _db.shoppingDao.updateItemFields(
      id,
      ShoppingItemsCompanion(
        status: Value(done ? 'done' : 'to_buy'),
        completedAt: Value(done ? at : null),
        updatedAt: Value(at),
      ),
    );
    await _db.shoppingDao.touchList(current.listId, at);
  }

  Future<void> deleteItem(String id) async {
    final current = await _db.shoppingDao.findItem(id);
    await _db.shoppingDao.deleteItem(id);
    if (current != null) {
      await _db.shoppingDao.touchList(current.listId, DateTime.now().toUtc());
    }
  }

  // ---- Prices linkage (PRD §7.1 / §5.5) -----------------------------------

  Stream<List<Product>> watchActiveProducts() =>
      _db.priceDao.watchActiveProducts();

  Future<bool> hasLinkedPrice(String itemId) async =>
      await _db.priceDao.findBySourceShoppingItem(itemId) != null;

  /// Creates a Product profile from a plain list item, then links the item.
  /// If the item is already linked, the existing product id is returned.
  Future<String> createProductFromItem(String itemId, {DateTime? now}) async {
    final item = await _db.shoppingDao.findItem(itemId);
    if (item == null) throw StateError('Shopping item not found: $itemId');
    if (item.productId != null) return item.productId!;
    final at = (now ?? DateTime.now()).toUtc();
    final id = newId();
    await _db.priceDao.insertProduct(
      ProductsCompanion.insert(
        id: id,
        name: item.nameSnapshot,
        specification: Value(item.specificationSnapshot),
        defaultUnit: Value(item.unit),
        createdAt: at,
        updatedAt: at,
      ),
    );
    await _db.shoppingDao.updateItemFields(
      itemId,
      ShoppingItemsCompanion(productId: Value(id), updatedAt: Value(at)),
    );
    return id;
  }

  /// Manual, idempotent sync of an actual unit price into price history.
  /// Returns the PriceRecord id, or null when the item cannot be synced
  /// (not linked to a Product, no actual price, or not Done).
  Future<String?> syncPriceFromItem(String itemId, {DateTime? now}) async {
    final item = await _db.shoppingDao.findItem(itemId);
    if (item == null) return null;
    final productId = item.productId;
    final priceMinor = item.actualUnitPriceMinor;
    if (productId == null || priceMinor == null || item.status != 'done') {
      return null;
    }
    final product = await _db.priceDao.findProduct(productId);
    if (product == null) return null;

    final at = (item.completedAt ?? (now ?? DateTime.now()).toUtc());
    final recordDate = DateFormat('yyyy-MM-dd').format(at.toLocal());
    final specification =
        item.specificationSnapshot ?? product.specification ?? '';

    final existing = await _db.priceDao.findBySourceShoppingItem(itemId);
    if (existing != null) {
      // Manual price records have no source id and are never overwritten.
      await _db.priceDao.updatePriceRecord(
        existing.copyWith(
          priceMinor: priceMinor,
          currency: item.currency,
          recordDate: recordDate,
          recordTime: at,
          specificationSnapshot: specification,
          quantity: Value(item.quantity),
          updatedAt: (now ?? DateTime.now()).toUtc(),
        ),
      );
      return existing.id;
    }

    final id = newId();
    await _db.priceDao.insertPriceRecord(
      PriceRecordsCompanion.insert(
        id: id,
        productId: productId,
        priceMinor: priceMinor,
        currency: item.currency,
        recordDate: recordDate,
        recordTime: at,
        specificationSnapshot: Value(specification),
        quantity: Value(item.quantity),
        sourceShoppingItemId: Value(itemId),
        createdAt: (now ?? DateTime.now()).toUtc(),
        updatedAt: (now ?? DateTime.now()).toUtc(),
      ),
    );
    return id;
  }
}
