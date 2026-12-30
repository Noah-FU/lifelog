import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import 'database_provider.dart';

final activeEventsProvider = StreamProvider<List<Event>>(
  (ref) => ref.watch(eventRepositoryProvider).watchActiveEvents(),
);

final activeShoppingListsProvider = StreamProvider<List<ShoppingList>>(
  (ref) => ref.watch(shoppingRepositoryProvider).watchActiveLists(),
);

final activeProductsProvider = StreamProvider<List<Product>>(
  (ref) => ref.watch(priceRepositoryProvider).watchActiveProducts(),
);
