import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../../app/design_tokens.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/utils/money.dart';
import '../../providers/price_providers.dart';

/// P-01 product row (PRD §6.2): optional image, name, brand/specification,
/// latest price + date, and the change vs. the previous record.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.item,
    required this.strings,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final PriceHomeItem item;
  final AppStrings strings;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final product = item.product;
    final summary = item.summary;
    final subtitle = [
      product.brand,
      product.specification,
    ].where((s) => s != null && s.trim().isNotEmpty).join(' · ');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              _ProductImage(path: product.imagePath),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name, style: theme.textTheme.titleMedium),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    if (summary == null)
                      Text(
                        strings.noPriceRecords,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      )
                    else ...[
                      Row(
                        children: [
                          Text(
                            Money.formatMinor(
                                summary.latestMinor, summary.currency),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            summary.latestDate,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      if (summary.hasChange) ...[
                        const SizedBox(height: 4),
                        _ChangeText(
                          text: strings.priceChangeText(
                            summary.changeMinor!,
                            summary.changePercent,
                            summary.currency,
                          ),
                          rising: summary.changeMinor! > 0,
                          falling: summary.changeMinor! < 0,
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: strings.moreActions,
                onSelected: (value) => switch (value) {
                  'open' => onOpen(),
                  'edit' => onEdit(),
                  'delete' => onDelete(),
                  _ => null,
                },
                itemBuilder: (context) => [
                  PopupMenuItem(value: 'open', child: Text(strings.details)),
                  PopupMenuItem(value: 'edit', child: Text(strings.edit)),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      strings.delete,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (path != null && path!.isNotEmpty && File(path!).existsSync()) {
      return ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(8)),
        child: Image.file(
          File(path!),
          width: 48,
          height: 48,
          fit: BoxFit.cover,
        ),
      );
    }
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: const BorderRadius.all(Radius.circular(8)),
      ),
      child: Icon(
        Icons.inventory_2_outlined,
        color: theme.colorScheme.onPrimaryContainer,
      ),
    );
  }
}

/// Red for a price rise, green for a drop (CN convention), with an explicit
/// arrow and sign so color is never the only cue (PRD §11.3).
class _ChangeText extends StatelessWidget {
  const _ChangeText({
    required this.text,
    required this.rising,
    required this.falling,
  });

  final String text;
  final bool rising;
  final bool falling;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppDesignTokens.of(context);
    final color = rising
        ? tokens.error
        : falling
            ? tokens.success
            : theme.colorScheme.onSurfaceVariant;
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: color,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
