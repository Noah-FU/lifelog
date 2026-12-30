import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/design_tokens.dart';
import '../../../../app/router.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/data_providers.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/providers/ticker_provider.dart';
import '../../../../core/widgets/async_error_view.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../providers/event_providers.dart';
import '../widgets/event_card.dart';

/// E-01 Events home (PRD §4.2): stable ordering, last occurrence,
/// elapsed interval, one-tap Record, create / edit / details / delete.
class EventsPage extends ConsumerWidget {
  const EventsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final itemsAsync = ref.watch(eventHomeItemsProvider);
    // Keeps elapsed intervals fresh at least once a minute while foreground.
    ref.watch(intervalTickerProvider);
    final now = DateTime.now();
    final repository = ref.read(eventRepositoryProvider);

    Future<void> recordNow(String eventId) async {
      await repository.recordNow(eventId);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.recordSaved)));
      }
    }

    Future<void> deleteEvent(String eventId) async {
      final confirmed = await showConfirmDialog(
        context,
        title: strings.deleteEventTitle,
        message: strings.deleteEventMessage,
        confirmLabel: strings.delete,
        cancelLabel: strings.cancel,
      );
      if (!confirmed) return;
      await repository.deleteEvent(eventId);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.eventDeleted)));
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.eventsTitle),
        actions: [
          IconButton(
            tooltip: strings.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: strings.newEvent,
        onPressed: () => context.push(AppRoutes.eventEditor()),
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
              ref.invalidate(activeEventsProvider);
              ref.invalidate(eventLastRecordTimesProvider);
            },
          ),
          data: (items) => items.isEmpty
              ? EmptyState(
                  icon: Icons.schedule_outlined,
                  title: strings.noEventsYet,
                  message: strings.noEventsHint,
                  actionLabel: strings.newEvent,
                  onAction: () => context.push(AppRoutes.eventEditor()),
                  illustration: AppDesignTokens.of(context)
                      .illustration(AppIllustration.events),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                  itemCount: items.length,
                  separatorBuilder: (context, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final id = item.event.id;
                    return EventCard(
                      item: item,
                      strings: strings,
                      now: now,
                      onRecord: () => recordNow(id),
                      onOpen: () => context.push(AppRoutes.eventDetail(id)),
                      onEdit: () => context.push(AppRoutes.eventEditor(id)),
                      onDelete: () => deleteEvent(id),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
