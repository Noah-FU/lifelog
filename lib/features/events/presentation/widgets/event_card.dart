import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/utils/event_icons.dart';
import '../../../../core/utils/time_interval.dart';
import '../../providers/event_providers.dart';

/// E-01 list item: icon, name, last occurrence, elapsed interval,
/// one-tap Record and the edit / details / delete overflow menu.
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.item,
    required this.strings,
    required this.now,
    required this.onRecord,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final EventHomeItem item;
  final AppStrings strings;
  final DateTime now;
  final VoidCallback onRecord;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final event = item.event;
    final accent = EventStyle.color(event.color);
    final last = item.lastRecordTime;
    final theme = Theme.of(context);

    return Card(
      child: ListTile(
        onTap: onOpen,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        leading: CircleAvatar(
          backgroundColor: accent.withValues(alpha: 0.16),
          child: Icon(EventStyle.icon(event.icon), color: accent),
        ),
        title: Text(event.name),
        subtitle: last == null
            ? Text(strings.noRecordsYet)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    '${strings.lastRecord}: ${strings.formatDateTime(last)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    strings.formatInterval(
                      TimeInterval.from(now.difference(last)),
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
        isThreeLine: last != null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: strings.recordNow,
              icon: const Icon(Icons.add_circle_outline),
              onPressed: onRecord,
            ),
            PopupMenuButton<String>(
              tooltip: strings.moreActions,
              onSelected: (value) => switch (value) {
                'details' => onOpen(),
                'edit' => onEdit(),
                'delete' => onDelete(),
                _ => null,
              },
              itemBuilder: (context) => [
                PopupMenuItem(value: 'details', child: Text(strings.details)),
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
    );
  }
}
