import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/design_tokens.dart';
import '../../../../app/router.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/price_stats.dart';
import '../../../../core/widgets/async_error_view.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../providers/price_providers.dart';
import '../widgets/price_chart.dart';

/// P-02 Product detail (PRD §6.5): product info, specification-grouped
/// statistics, time-range line chart and the price history list.
class ProductDetailPage extends ConsumerStatefulWidget {
  const ProductDetailPage({super.key, required this.productId});

  final String productId;

  @override
  ConsumerState<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends ConsumerState<ProductDetailPage> {
  String _specKey = kDefaultSpecKey;
  PriceRange _range = PriceRange.all;

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final currency = ref.watch(settingsProvider).valueOrNull?.currency ?? 'USD';
    final productAsync = ref.watch(productDetailProvider(widget.productId));
    final recordsAsync = ref.watch(priceRecordsProvider(widget.productId));
    final specKeysAsync = ref.watch(priceSpecKeysProvider(widget.productId));
    final repository = ref.read(priceRepositoryProvider);

    Future<void> deleteRecord(String id) async {
      final confirmed = await showConfirmDialog(
        context,
        title: strings.deletePriceRecordTitle,
        message: strings.deletePriceRecordMessage,
        confirmLabel: strings.delete,
        cancelLabel: strings.cancel,
      );
      if (!confirmed) return;
      await repository.deletePriceRecord(id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.priceRecordDeleted)),
        );
      }
    }

    if (productAsync.isLoading || recordsAsync.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.details)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (productAsync.hasError || recordsAsync.hasError) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.details)),
        body: AsyncErrorView(
          title: strings.loadError,
          detail: '${productAsync.error ?? recordsAsync.error}',
          retryLabel: strings.retry,
          onRetry: () {
            ref.invalidate(productDetailProvider(widget.productId));
            ref.invalidate(priceRecordsProvider(widget.productId));
          },
        ),
      );
    }
    final product = productAsync.valueOrNull;
    if (product == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.details)),
        body: Center(child: Text(strings.productMissing)),
      );
    }

    final allRecords = recordsAsync.valueOrNull ?? const <PriceRecord>[];
    final keys = specKeysAsync.valueOrNull ?? const <String>[kDefaultSpecKey];
    // Fall back to the first available group (e.g. the product's own default
    // specification) so statistics never silently land on an empty group.
    final effectiveSpec = keys.contains(_specKey) ? _specKey : keys.first;
    final statsAsync = ref.watch(
      priceStatsProvider(
        (productId: widget.productId, specKey: effectiveSpec),
      ),
    );
    // The history list shows all records of this spec group, including ones in
    // another currency (displayed with their own currency), while statistics
    // and the chart only compare records in the default currency (§10.3).
    final history = allRecords
        .where((r) => priceSpecKeyOf(r, product) == effectiveSpec)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(product.name),
        actions: [
          IconButton(
            tooltip: strings.edit,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () =>
                context.push(AppRoutes.productEditor(widget.productId)),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(
          AppRoutes.priceRecordEditor(widget.productId),
        ),
        icon: const Icon(Icons.add),
        label: Text(strings.addPriceRecord),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            _ProductInfoCard(product: product, strings: strings),
            const SizedBox(height: 16),
            if (keys.length > 1) ...[
              Text(strings.specificationGroupLabel,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final key in keys)
                    ChoiceChip(
                      label: Text(key == kDefaultSpecKey
                          ? strings.defaultSpecification
                          : key),
                      selected: key == effectiveSpec,
                      onSelected: (_) => setState(() {
                        _specKey = key;
                        _range = PriceRange.all;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            statsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => AsyncErrorView(
                title: strings.loadError,
                detail: '$error',
                retryLabel: strings.retry,
                onRetry: () => ref.invalidate(
                  priceRecordsProvider(widget.productId),
                ),
              ),
              data: (stats) => _StatsCard(
                stats: stats,
                currency: currency,
                strings: strings,
              ),
            ),
            const SizedBox(height: 16),
            PriceChart(
              series: statsAsync.valueOrNull?.series ?? const <PriceRecord>[],
              range: _range,
              onRangeChanged: (value) => setState(() => _range = value),
              currency: currency,
              strings: strings,
            ),
            const SizedBox(height: 24),
            Text(strings.priceHistoryTitle,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (history.isEmpty)
              EmptyState(
                icon: Icons.price_check_outlined,
                title: strings.noPriceRecordsYet,
                message: strings.noPriceRecordsHint,
                actionLabel: strings.addPriceRecord,
                onAction: () => context.push(
                  AppRoutes.priceRecordEditor(widget.productId),
                ),
              )
            else
              for (final record in history)
                _HistoryTile(
                  record: record,
                  strings: strings,
                  onEdit: () => context.push(
                    AppRoutes.priceRecordEditor(widget.productId, record.id),
                  ),
                  onDelete: () => deleteRecord(record.id),
                ),
          ],
        ),
      ),
    );
  }
}

class _ProductInfoCard extends StatelessWidget {
  const _ProductInfoCard({required this.product, required this.strings});

  final Product product;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final image = product.imagePath;
    final hasImage =
        image != null && image.isNotEmpty && File(image).existsSync();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(10)),
              child: hasImage
                  ? Image.file(File(image),
                      width: 72, height: 72, fit: BoxFit.cover)
                  : Container(
                      width: 72,
                      height: 72,
                      color: theme.colorScheme.primaryContainer,
                      child: Icon(Icons.inventory_2_outlined,
                          color: theme.colorScheme.onPrimaryContainer),
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  for (final entry in [
                    (strings.brandLabel, product.brand),
                    (strings.specificationLabel, product.specification),
                    (strings.categoryLabel, product.category),
                    (strings.defaultUnitLabel, product.defaultUnit),
                  ])
                    if (entry.$2 != null && entry.$2!.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          '${entry.$1}: ${entry.$2}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                  if (product.note != null && product.note!.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(product.note!,
                          style: theme.textTheme.bodySmall),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({
    required this.stats,
    required this.currency,
    required this.strings,
  });

  final PriceStats stats;
  final String currency;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    String money(int? minor) =>
        minor == null ? '—' : Money.formatMinor(minor, currency);
    final entries = [
      (strings.latestPriceLabel, money(stats.latestMinor)),
      (strings.highestPriceLabel, money(stats.highestMinor)),
      (strings.lowestPriceLabel, money(stats.lowestMinor)),
      (strings.averagePriceLabel, money(stats.averageMinor)),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.priceStatsTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 14),
            Row(
              children: [
                for (final entry in entries)
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          entry.$2,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          entry.$1,
                          style: theme.textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(strings.priceChangeLabel),
                _ChangeValue(stats: stats, currency: currency, strings: strings),
              ],
            ),
            if (stats.latestDate != null) ...[
              const SizedBox(height: 6),
              Text(
                '${strings.dateLabel}: ${stats.latestDate}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (stats.mismatchedCurrencyCount > 0) ...[
              const SizedBox(height: 10),
              Text(
                strings.priceCurrencyHint(stats.mismatchedCurrencyCount),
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

class _ChangeValue extends StatelessWidget {
  const _ChangeValue({
    required this.stats,
    required this.currency,
    required this.strings,
  });

  final PriceStats stats;
  final String currency;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppDesignTokens.of(context);
    if (!stats.hasChange) {
      return Text(stats.isEmpty ? '—' : strings.noChangeYet,
          style: theme.textTheme.bodySmall);
    }
    final change = stats.changeMinor!;
    final color = change > 0
        ? tokens.error
        : change < 0
            ? tokens.success
            : theme.colorScheme.onSurfaceVariant;
    return Text(
      strings.priceChangeText(change, stats.changePercent, currency),
      style: theme.textTheme.titleSmall?.copyWith(
        color: color,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.record,
    required this.strings,
    required this.onEdit,
    required this.onDelete,
  });

  final PriceRecord record;
  final AppStrings strings;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final details = <String>[
      if (record.store != null && record.store!.trim().isNotEmpty)
        record.store!.trim(),
      if (record.quantity != null && record.quantity!.trim().isNotEmpty)
        record.quantity!.trim(),
      if (record.specificationSnapshot.trim().isNotEmpty)
        record.specificationSnapshot.trim(),
    ];
    return Card(
      child: ListTile(
        leading: const Icon(Icons.price_change_outlined),
        title: Row(
          children: [
            Text(
              Money.formatMinor(record.priceMinor, record.currency),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              record.recordDate,
              style: theme.textTheme.bodySmall,
            ),
            if (details.isNotEmpty)
              Text(details.join(' · '), style: theme.textTheme.bodySmall),
            if (record.note != null && record.note!.trim().isNotEmpty)
              Text(record.note!, style: theme.textTheme.bodySmall),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: strings.edit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: onEdit,
            ),
            IconButton(
              tooltip: strings.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
