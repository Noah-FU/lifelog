import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/data_providers.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../core/utils/price_stats.dart';

/// A product with its latest price summary, used by the P-01 list.
class PriceHomeItem {
  const PriceHomeItem({required this.product, this.summary});

  final Product product;
  final ProductPriceSummary? summary;
}

final priceHomeSummariesProvider =
    StreamProvider<Map<String, ProductPriceSummary>>(
  (ref) => ref.watch(priceRepositoryProvider).watchHomeSummaries(),
);

final priceHomeItemsProvider = Provider<AsyncValue<List<PriceHomeItem>>>((ref) {
  final summaries =
      ref.watch(priceHomeSummariesProvider).valueOrNull ?? const {};
  return ref.watch(activeProductsProvider).whenData(
        (products) => products
            .map((p) => PriceHomeItem(product: p, summary: summaries[p.id]))
            .toList(),
      );
});

final productDetailProvider = StreamProvider.family<Product?, String>(
  (ref, id) => ref.watch(priceRepositoryProvider).watchProduct(id),
);

final priceRecordsProvider = StreamProvider.family<List<PriceRecord>, String>(
  (ref, id) => ref.watch(priceRepositoryProvider).watchPriceRecords(id),
);

/// Specification groups present in a product's history. The product's own
/// default specification (or the default group when it has none) is always
/// first and selected initially, so a product with a default spec never
/// opens on an empty group (PRD §6.4 / §10.3).
final priceSpecKeysProvider =
    Provider.family<AsyncValue<List<String>>, String>((ref, productId) {
  final product = ref.watch(productDetailProvider(productId)).valueOrNull;
  return ref.watch(priceRecordsProvider(productId)).whenData((records) {
    if (product == null) return const <String>[kDefaultSpecKey];
    final specification = (product.specification ?? '').trim();
    final defaultGroup =
        specification.isEmpty ? kDefaultSpecKey : specification;
    final groups = <String>{defaultGroup};
    for (final record in records) {
      groups.add(priceSpecKeyOf(record, product));
    }
    final sorted = groups.toList()
      ..sort((a, b) {
        if (a == defaultGroup) return -1;
        if (b == defaultGroup) return 1;
        return a.toLowerCase().compareTo(b.toLowerCase());
      });
    return sorted;
  });
});

typedef PriceStatsArgs = ({String productId, String specKey});

/// Statistics for the selected specification group and the default currency,
/// recomputed from raw records on every change (PRD §6.5 / §10.3).
final priceStatsProvider =
    Provider.family<AsyncValue<PriceStats>, PriceStatsArgs>((ref, args) {
  final currency =
      ref.watch(settingsProvider).valueOrNull?.currency ?? 'USD';
  final productAsync = ref.watch(productDetailProvider(args.productId));
  final recordsAsync = ref.watch(priceRecordsProvider(args.productId));
  if (productAsync.hasError) {
    return AsyncValue<PriceStats>.error(
        productAsync.error!, productAsync.stackTrace ?? StackTrace.empty);
  }
  if (recordsAsync.hasError) {
    return AsyncValue<PriceStats>.error(
        recordsAsync.error!, recordsAsync.stackTrace ?? StackTrace.empty);
  }
  if (productAsync.isLoading || recordsAsync.isLoading) {
    return const AsyncValue<PriceStats>.loading();
  }
  final product = productAsync.valueOrNull;
  final records = recordsAsync.valueOrNull ?? const <PriceRecord>[];
  return AsyncValue<PriceStats>.data(
    product == null
        ? PriceStats.empty
        : computePriceStats(
            records,
            product: product,
            currency: currency,
            specKey: args.specKey,
          ),
  );
});
