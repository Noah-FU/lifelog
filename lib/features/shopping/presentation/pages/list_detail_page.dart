import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/shopping_stats.dart';
import '../../../../core/widgets/async_error_view.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../providers/shopping_providers.dart';
import '../widgets/shopping_item_card.dart';

/// S-02 List detail (PRD §5.4): progress, money totals, To Buy / Done
/// grouping, one-tap status toggle and manual price-history linkage.
class ListDetailPage extends ConsumerWidget {
  const ListDetailPage({super.key, required this.listId});

  final String listId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final currency = ref.watch(settingsProvider).valueOrNull?.currency ?? 'USD';
    final listAsync = ref.watch(shoppingListProvider(listId));
    final itemsAsync = ref.watch(shoppingItemsProvider(listId));
    final statsAsync = ref.watch(shoppingStatsProvider(listId));
    final repository = ref.read(shoppingRepositoryProvider);

    Future<void> toggle(
      String itemId,
      bool done,
      String? productId,
      int? actualPrice,
    ) async {
      await repository.setItemDone(id: itemId, done: done);
      if (!done ||
          productId == null ||
          actualPrice == null ||
          await repository.hasLinkedPrice(itemId) ||
          !context.mounted) {
        return;
      }
      // PRD §5.5 / §7.1: offer the manual price-history sync once, on Done.
      final confirmed = await showConfirmDialog(
        context,
        title: strings.priceLinkTitle,
        message: strings.priceLinkMessage,
        confirmLabel: strings.confirm,
        cancelLabel: strings.cancel,
        destructive: false,
      );
      if (!confirmed) return;
      await repository.syncPriceFromItem(itemId);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.priceLinked)));
      }
    }

    Future<void> deleteItem(String itemId) async {
      final confirmed = await showConfirmDialog(
        context,
        title: strings.deleteItemTitle,
        message: strings.deleteItemMessage,
        confirmLabel: strings.delete,
        cancelLabel: strings.cancel,
      );
      if (!confirmed) return;
      await repository.deleteItem(itemId);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.itemDeleted)));
      }
    }

    if (listAsync.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.details)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (listAsync.hasError) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.details)),
        body: AsyncErrorView(
          title: strings.loadError,
          detail: '${listAsync.error}',
          retryLabel: strings.retry,
          onRetry: () => ref.invalidate(shoppingListProvider(listId)),
        ),
      );
    }
    final list = listAsync.valueOrNull;
    if (list == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.details)),
        body: Center(child: Text(strings.listMissing)),
      );
    }
    final archived = list.status == 'archived';
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(list.name),
        actions: [
          if (archived)
            IconButton(
              tooltip: strings.restore,
              icon: const Icon(Icons.unarchive_outlined),
              onPressed: () async {
                await repository.restoreList(listId);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(strings.listRestored)),
                  );
                }
              },
            )
          else
            IconButton(
              tooltip: strings.edit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push(AppRoutes.listEditor(listId)),
            ),
        ],
      ),
      floatingActionButton: archived
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.push(AppRoutes.itemEditor(listId)),
              icon: const Icon(Icons.add),
              label: Text(strings.addItem),
            ),
      body: SafeArea(
        child: itemsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AsyncErrorView(
            title: strings.loadError,
            detail: '$error',
            retryLabel: strings.retry,
            onRetry: () => ref.invalidate(shoppingItemsProvider(listId)),
          ),
          data: (items) {
            final toBuy = items.where((i) => i.status != 'done').toList();
            final done = items.where((i) => i.status == 'done').toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                if (archived) ...[
                  Card(
                    color: theme.colorScheme.secondaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          const Icon(Icons.lock_outline),
                          const SizedBox(width: 12),
                          Expanded(child: Text(strings.archivedBanner)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                statsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (error, _) => AsyncErrorView(
                    title: strings.loadError,
                    detail: '$error',
                    retryLabel: strings.retry,
                    onRetry: () =>
                        ref.invalidate(shoppingItemsProvider(listId)),
                  ),
                  data: (stats) => _SummaryCard(
                    stats: stats,
                    currency: currency,
                  ),
                ),
                const SizedBox(height: 20),
                if (items.isEmpty)
                  EmptyState(
                    icon: Icons.playlist_add_outlined,
                    title: strings.noItemsYet,
                    message: strings.noItemsHint,
                    actionLabel: archived ? null : strings.addItem,
                    onAction: archived
                        ? null
                        : () => context.push(AppRoutes.itemEditor(listId)),
                  )
                else ...[
                  _SectionTitle(title: strings.toBuySection, count: toBuy.length),
                  if (toBuy.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        strings.allItemsDone,
                        style: theme.textTheme.bodySmall,
                      ),
                    )
                  else
                    for (final item in toBuy)
                      ShoppingItemCard(
                        item: item,
                        strings: strings,
                        enabled: !archived,
                        onToggle: (value) => toggle(
                          item.id,
                          value,
                          item.productId,
                          item.actualUnitPriceMinor,
                        ),
                        onEdit: () =>
                            context.push(AppRoutes.itemEditor(listId, item.id)),
                        onDelete: () => deleteItem(item.id),
                      ),
                  const SizedBox(height: 16),
                  _SectionTitle(title: strings.doneSection, count: done.length),
                  for (final item in done)
                    ShoppingItemCard(
                      item: item,
                      strings: strings,
                      enabled: !archived,
                      onToggle: (value) => toggle(
                        item.id,
                        value,
                        item.productId,
                        item.actualUnitPriceMinor,
                      ),
                      onEdit: () =>
                          context.push(AppRoutes.itemEditor(listId, item.id)),
                      onDelete: () => deleteItem(item.id),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(width: 8),
            Text('$count', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );
}

class _SummaryCard extends ConsumerWidget {
  const _SummaryCard({required this.stats, required this.currency});

  final ShoppingStats stats;
  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(strings.progressLabel,
                    style: theme.textTheme.titleMedium),
                Text(
                  '${stats.done} / ${stats.total}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              child: LinearProgressIndicator(
                value: stats.progress,
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _Metric(label: strings.totalItemsLabel, value: '${stats.total}'),
                _Metric(label: strings.doneCountLabel, value: '${stats.done}'),
                _Metric(
                    label: strings.toBuyCountLabel, value: '${stats.toBuy}'),
              ],
            ),
            const Divider(height: 24),
            _AmountRow(
              label: strings.estimatedTotalLabel,
              value: Money.formatMinor(stats.estimatedTotalMinor, currency),
            ),
            const SizedBox(height: 6),
            _AmountRow(
              label: strings.actualTotalLabel,
              value: Money.formatMinor(stats.actualTotalMinor, currency),
            ),
            if (stats.mismatchedCurrencyCount > 0) ...[
              const SizedBox(height: 10),
              Text(
                strings.currencyMismatchHint(stats.mismatchedCurrencyCount),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(value, style: theme.textTheme.titleMedium),
          Text(label,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600)),
        ],
      );
}
