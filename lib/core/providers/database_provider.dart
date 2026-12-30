import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/event_repository.dart';
import '../../data/repositories/price_repository.dart';
import '../../data/repositories/shopping_repository.dart';
import '../database/app_database.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.defaults();
  ref.onDispose(db.close);
  return db;
});

final eventRepositoryProvider =
    Provider<EventRepository>((ref) => EventRepository(ref.watch(databaseProvider)));

final shoppingRepositoryProvider = Provider<ShoppingRepository>(
  (ref) => ShoppingRepository(ref.watch(databaseProvider)),
);

final priceRepositoryProvider =
    Provider<PriceRepository>((ref) => PriceRepository(ref.watch(databaseProvider)));
