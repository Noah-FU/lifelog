import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/data_providers.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../core/utils/shopping_stats.dart';

/// A list plus its live item counts, used by the S-01 home page.
class ShoppingHomeItem {
  const ShoppingHomeItem({required this.list, required this.counts});

  final ShoppingList list;
  final ShoppingListCounts counts;
}

final shoppingListCountsProvider =
    StreamProvider<Map<String, ShoppingListCounts>>(
  (ref) => ref.watch(shoppingRepositoryProvider).watchListCounts(),
);

final shoppingHomeItemsProvider =
    Provider<AsyncValue<List<ShoppingHomeItem>>>((ref) {
  final counts = ref.watch(shoppingListCountsProvider).valueOrNull ??
      const <String, ShoppingListCounts>{};
  return ref.watch(activeShoppingListsProvider).whenData(
        (lists) => lists
            .map(
              (list) => ShoppingHomeItem(
                list: list,
                counts: counts[list.id] ??
                    const ShoppingListCounts(total: 0, done: 0),
              ),
            )
            .toList(),
      );
});

final archivedShoppingListsProvider = StreamProvider<List<ShoppingList>>(
  (ref) => ref.watch(shoppingRepositoryProvider).watchArchivedLists(),
);

final shoppingListProvider = StreamProvider.family<ShoppingList?, String>(
  (ref, id) => ref.watch(shoppingRepositoryProvider).watchList(id),
);

final shoppingItemsProvider = StreamProvider.family<List<ShoppingItem>, String>(
  (ref, id) => ref.watch(shoppingRepositoryProvider).watchItems(id),
);

/// Stats are recomputed from raw items on every change (§5.4).
/// The default currency is the only one included in money totals.
final shoppingStatsProvider =
    Provider.family<AsyncValue<ShoppingStats>, String>((ref, listId) {
  final currency = ref.watch(settingsProvider).valueOrNull?.currency ?? 'USD';
  return ref.watch(shoppingItemsProvider(listId)).whenData(
        (items) => computeShoppingStats(items, currency: currency),
      );
});

/// Product profiles available for linking from S-04 (PRD §7.1).
final linkableProductsProvider = StreamProvider<List<Product>>(
  (ref) => ref.watch(shoppingRepositoryProvider).watchActiveProducts(),
);
