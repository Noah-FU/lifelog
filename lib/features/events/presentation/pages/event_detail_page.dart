import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/providers/ticker_provider.dart';
import '../../../../core/utils/event_icons.dart';
import '../../../../core/utils/event_stats.dart';
import '../../../../core/utils/time_interval.dart';
import '../../../../core/widgets/async_error_view.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../providers/event_providers.dart';

/// E-03 Event detail (PRD §4.4): last record, elapsed interval,
/// recomputed statistics and the history list.
class EventDetailPage extends ConsumerWidget {
  const EventDetailPage({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final eventAsync = ref.watch(eventDetailProvider(eventId));
    final recordsAsync = ref.watch(eventRecordsProvider(eventId));
    final statsAsync = ref.watch(eventStatsProvider(eventId));
    ref.watch(intervalTickerProvider);
    final now = DateTime.now();
    final repository = ref.read(eventRepositoryProvider);

    Future<void> recordNow() async {
      await repository.recordNow(eventId);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.recordSaved)));
      }
    }

    Future<void> deleteRecord(String recordId) async {
      final confirmed = await showConfirmDialog(
        context,
        title: strings.deleteRecordTitle,
        message: strings.deleteRecordMessage,
        confirmLabel: strings.delete,
        cancelLabel: strings.cancel,
      );
      if (!confirmed) return;
      await repository.deleteRecord(recordId);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.recordDeleted)));
      }
    }

    if (eventAsync.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.details)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (eventAsync.hasError) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.details)),
        body: AsyncErrorView(
          title: strings.loadError,
          detail: '${eventAsync.error}',
          retryLabel: strings.retry,
          onRetry: () => ref.invalidate(eventDetailProvider(eventId)),
        ),
      );
    }
    final event = eventAsync.valueOrNull;
    if (event == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.details)),
        body: Center(child: Text(strings.eventMissing)),
      );
    }

    final accent = EventStyle.color(event.color);
    final records = recordsAsync.valueOrNull ?? const <EventRecord>[];
    final last = records.isEmpty ? null : records.first.recordTime;

    return Scaffold(
      appBar: AppBar(
        title: Text(event.name),
        actions: [
          IconButton(
            tooltip: strings.edit,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push(AppRoutes.eventEditor(eventId)),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.recordEditor(eventId)),
        icon: const Icon(Icons.add),
        label: Text(strings.addRecordTitle),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: accent.withValues(alpha: 0.16),
                          child: Icon(EventStyle.icon(event.icon), color: accent),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            event.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      last == null
                          ? strings.noRecordsYet
                          : '${strings.lastRecord}: ${strings.formatDateTime(last)}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      last == null
                          ? strings.noRecordsYet
                          : strings.formatInterval(
                              TimeInterval.from(now.difference(last)),
                            ),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: recordNow,
                      icon: const Icon(Icons.add_circle_outline),
                      label: Text(strings.recordNow),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(strings.statsTitle,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            statsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => AsyncErrorView(
                title: strings.loadError,
                detail: '$error',
                retryLabel: strings.retry,
                onRetry: () => ref.invalidate(eventRecordsProvider(eventId)),
              ),
              data: (value) => _StatsCard(stats: value),
            ),
            const SizedBox(height: 24),
            Text(strings.historyTitle,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            recordsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => AsyncErrorView(
                title: strings.loadError,
                detail: '$error',
                retryLabel: strings.retry,
                onRetry: () => ref.invalidate(eventRecordsProvider(eventId)),
              ),
              data: (value) => value.isEmpty
                  ? EmptyState(
                      icon: Icons.event_note_outlined,
                      title: strings.noRecordsYet,
                      message: strings.noRecordsHint,
                    )
                  : Column(
                      children: [
                        for (final record in value)
                          Card(
                            child: ListTile(
                              leading: const Icon(Icons.event_note_outlined),
                              title:
                                  Text(strings.formatDateTime(record.recordTime)),
                              subtitle: record.note == null ||
                                      record.note!.trim().isEmpty
                                  ? null
                                  : Text(record.note!),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: strings.edit,
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => context.push(
                                      AppRoutes.recordEditor(
                                          eventId, record.id),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: strings.delete,
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () =>
                                        deleteRecord(record.id),
                                  ),
                                ],
                              ),
                            ),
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

class _StatsCard extends ConsumerWidget {
  const _StatsCard({required this.stats});

  final EventStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final entries = [
      (strings.todayLabel, '${stats.today}'),
      (strings.weekLabel, '${stats.thisWeek}'),
      (strings.monthLabel, '${stats.thisMonth}'),
      (strings.totalLabel, '${stats.total}'),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                for (final entry in entries)
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          entry.$2,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          entry.$1,
                          style: Theme.of(context).textTheme.bodySmall,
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
                Text(strings.averageIntervalLabel),
                Text(
                  stats.averageInterval == null
                      ? strings.notEnoughData
                      : strings.formatDuration(stats.averageInterval!),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
