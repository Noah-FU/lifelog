import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/settings_provider.dart';
import '../../../../core/utils/shopping_stats.dart';
import '../../../../core/widgets/async_error_view.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../providers/shopping_providers.dart';
import '../widgets/shopping_list_card.dart';

/// Archived lists stay readable and can be restored (PRD §5.2, §5.3, §12.2).
class ArchivedListsPage extends ConsumerWidget {
  const ArchivedListsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final listsAsync = ref.watch(archivedShoppingListsProvider);
    final counts = ref.watch(shoppingListCountsProvider).valueOrNull ??
        const <String, ShoppingListCounts>{};
    final repository = ref.read(shoppingRepositoryProvider);

    Future<void> restore(String id) async {
      await repository.restoreList(id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.listRestored)));
      }
    }

    Future<void> delete(String id) async {
      final confirmed = await showConfirmDialog(
        context,
        title: strings.deleteListTitle,
        message: strings.deleteListMessage,
        confirmLabel: strings.delete,
        cancelLabel: strings.cancel,
      );
      if (!confirmed) return;
      await repository.deleteList(id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.listDeleted)));
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(strings.archivedLists)),
      body: SafeArea(
        child: listsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AsyncErrorView(
            title: strings.loadError,
            detail: '$error',
            retryLabel: strings.retry,
            onRetry: () => ref.invalidate(archivedShoppingListsProvider),
          ),
          data: (lists) => lists.isEmpty
              ? EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: strings.noArchivedLists,
                  message: strings.noArchivedHint,
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: lists.length,
                  separatorBuilder: (context, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final list = lists[index];
                    final id = list.id;
                    return ShoppingListCard(
                      item: ShoppingHomeItem(
                        list: list,
                        counts: counts[id] ??
                            const ShoppingListCounts(total: 0, done: 0),
                      ),
                      strings: strings,
                      archived: true,
                      onOpen: () => context.push(AppRoutes.listDetail(id)),
                      onEdit: () {},
                      onArchive: () {},
                      onRestore: () => restore(id),
                      onDelete: () => delete(id),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
