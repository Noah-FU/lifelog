import 'package:material_ui/material_ui.dart';

import '../../../../app/design_tokens.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/shopping_stats.dart';

/// S-02 item row: Done checkbox, name (struck through when Done),
/// quantity + unit, unit price and the edit / delete overflow menu.
class ShoppingItemCard extends StatelessWidget {
  const ShoppingItemCard({
    super.key,
    required this.item,
    required this.strings,
    required this.enabled,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final ShoppingItem item;
  final AppStrings strings;
  final bool enabled;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppDesignTokens.of(context);
    final isDone = item.status == 'done';
    final quantity = quantityOf(item);
    final unit = item.unit?.trim() ?? '';
    final actual = item.actualUnitPriceMinor;
    final estimated = item.estimatedUnitPriceMinor;
    String? priceLabel;
    String? priceText;
    if (isDone && actual != null) {
      priceLabel = strings.actualPriceLabel;
      priceText = Money.formatMinor(actual, item.currency);
    } else if (estimated != null) {
      priceLabel = strings.estimatedPriceLabel;
      priceText = Money.formatMinor(estimated, item.currency);
    }
    final note = item.note?.trim() ?? '';
    final specification = item.specificationSnapshot?.trim() ?? '';

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
        leading: Checkbox(
          value: isDone,
          onChanged: enabled ? (value) => onToggle(value ?? false) : null,
          fillColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? tokens.success
                : Colors.transparent,
          ),
          checkColor: Colors.white,
          side: BorderSide(color: tokens.border),
        ),
        title: Text(
          item.nameSnapshot,
          style: isDone
              ? TextStyle(
                  decoration: TextDecoration.lineThrough,
                  color: theme.colorScheme.onSurfaceVariant,
                )
              : null,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 3),
            Text(
              '${Money.formatQuantity(quantity)}${unit.isEmpty ? '' : ' $unit'}'
              '${specification.isEmpty ? '' : '  ·  $specification'}',
              style: theme.textTheme.bodySmall,
            ),
            if (priceText != null) ...[
              const SizedBox(height: 2),
              Text(
                '$priceLabel: $priceText',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
            if (note.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(note, style: theme.textTheme.bodySmall),
            ],
          ],
        ),
        trailing: enabled
            ? PopupMenuButton<String>(
                tooltip: strings.moreActions,
                onSelected: (value) => switch (value) {
                  'edit' => onEdit(),
                  'delete' => onDelete(),
                  _ => null,
                },
                itemBuilder: (context) => [
                  PopupMenuItem(value: 'edit', child: Text(strings.edit)),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      strings.delete,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ],
              )
            : null,
      ),
    );
  }
}
