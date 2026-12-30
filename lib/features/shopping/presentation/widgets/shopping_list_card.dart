import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../providers/shopping_providers.dart';

/// S-01 list row: name, description, counts, progress, updated time and
/// the details / edit / archive / restore / delete overflow menu.
class ShoppingListCard extends StatelessWidget {
  const ShoppingListCard({
    super.key,
    required this.item,
    required this.strings,
    required this.archived,
    required this.onOpen,
    required this.onEdit,
    required this.onArchive,
    required this.onRestore,
    required this.onDelete,
  });

  final ShoppingHomeItem item;
  final AppStrings strings;
  final bool archived;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final list = item.list;
    final counts = item.counts;
    final description = list.description?.trim() ?? '';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    archived
                        ? Icons.inventory_2_outlined
                        : Icons.shopping_bag_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(list.name, style: theme.textTheme.titleMedium),
                        if (description.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: strings.moreActions,
                    onSelected: (value) => switch (value) {
                      'open' => onOpen(),
                      'edit' => onEdit(),
                      'archive' => onArchive(),
                      'restore' => onRestore(),
                      'delete' => onDelete(),
                      _ => null,
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                          value: 'open', child: Text(strings.details)),
                      if (!archived)
                        PopupMenuItem(value: 'edit', child: Text(strings.edit)),
                      if (!archived)
                        PopupMenuItem(
                            value: 'archive', child: Text(strings.archive)),
                      if (archived)
                        PopupMenuItem(
                            value: 'restore', child: Text(strings.restore)),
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
              const SizedBox(height: 10),
              Row(
                children: [
                  _Count(label: strings.totalItemsLabel, value: counts.total),
                  _Count(label: strings.doneCountLabel, value: counts.done),
                  _Count(label: strings.toBuyCountLabel, value: counts.toBuy),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(4)),
                child: LinearProgressIndicator(
                  value: counts.progress,
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${strings.updatedAt}: ${strings.formatDateTime(list.updatedAt)}'
                '  ·  ${archived ? strings.archivedLabel : strings.activeLabel}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$value', style: theme.textTheme.titleMedium),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
