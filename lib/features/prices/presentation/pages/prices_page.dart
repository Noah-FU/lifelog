import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/design_tokens.dart';
import '../../../../app/router.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/data_providers.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/widgets/async_error_view.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../providers/price_providers.dart';
import '../widgets/product_card.dart';

/// P-01 Prices home (PRD §6.2): latest price + date + change per product,
/// create / details / edit / delete, and the empty state.
class PricesPage extends ConsumerWidget {
  const PricesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final itemsAsync = ref.watch(priceHomeItemsProvider);
    final repository = ref.read(priceRepositoryProvider);

    Future<void> delete(String id) async {
      // State the exact impact before a confirmed soft delete (PRD §6.3).
      final records = await repository.watchPriceRecords(id).first;
      final references = await repository.countShoppingReferences(id);
      if (!context.mounted) return;
      final confirmed = await showConfirmDialog(
        context,
        title: strings.deleteProductTitle,
        message: strings.deleteProductMessage(records.length, references),
        confirmLabel: strings.delete,
        cancelLabel: strings.cancel,
      );
      if (!confirmed) return;
      await repository.softDeleteProduct(id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.productDeleted)));
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.pricesTitle),
        actions: [
          IconButton(
            tooltip: strings.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: strings.addProduct,
        onPressed: () => context.push(AppRoutes.productEditor()),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: itemsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AsyncErrorView(
            title: strings.loadError,
            detail: '$error',
            retryLabel: strings.retry,
            onRetry: () {
              ref.invalidate(activeProductsProvider);
              ref.invalidate(priceHomeSummariesProvider);
            },
          ),
          data: (items) => items.isEmpty
              ? EmptyState(
                  icon: Icons.price_change_outlined,
                  title: strings.noProductsYet,
                  message: strings.noProductsHint,
                  actionLabel: strings.addProduct,
                  onAction: () => context.push(AppRoutes.productEditor()),
                  illustration: AppDesignTokens.of(context)
                      .illustration(AppIllustration.prices),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                  itemCount: items.length,
                  separatorBuilder: (context, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final id = item.product.id;
                    return ProductCard(
                      item: item,
                      strings: strings,
                      onOpen: () => context.push(AppRoutes.productDetail(id)),
                      onEdit: () => context.push(AppRoutes.productEditor(id)),
                      onDelete: () => delete(id),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
