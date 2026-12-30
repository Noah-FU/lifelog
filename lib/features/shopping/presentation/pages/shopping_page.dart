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
import '../../providers/shopping_providers.dart';
import '../widgets/shopping_list_card.dart';

/// S-01 Shopping home (PRD §5.2): lists ordered by recent update, item
/// counts and progress, create / details / edit / archive / delete and the
/// Archived entry point.
class ShoppingPage extends ConsumerWidget {
  const ShoppingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final itemsAsync = ref.watch(shoppingHomeItemsProvider);
    final repository = ref.read(shoppingRepositoryProvider);

    Future<void> archive(String id) async {
      await repository.archiveList(id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.listArchived)));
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
      appBar: AppBar(
        title: Text(strings.shoppingTitle),
        actions: [
          IconButton(
            tooltip: strings.archivedLists,
            icon: const Icon(Icons.inventory_2_outlined),
            onPressed: () => context.push(AppRoutes.archivedLists),
          ),
          IconButton(
            tooltip: strings.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: strings.newList,
        onPressed: () => context.push(AppRoutes.listEditor()),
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
              ref.invalidate(activeShoppingListsProvider);
              ref.invalidate(shoppingListCountsProvider);
            },
          ),
          data: (items) => items.isEmpty
              ? EmptyState(
                  icon: Icons.shopping_bag_outlined,
                  title: strings.noListsYet,
                  message: strings.noListsHint,
                  actionLabel: strings.newList,
                  onAction: () => context.push(AppRoutes.listEditor()),
                  illustration: AppDesignTokens.of(context)
                      .illustration(AppIllustration.shopping),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                  itemCount: items.length,
                  separatorBuilder: (context, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final id = item.list.id;
                    return ShoppingListCard(
                      item: item,
                      strings: strings,
                      archived: false,
                      onOpen: () => context.push(AppRoutes.listDetail(id)),
                      onEdit: () => context.push(AppRoutes.listEditor(id)),
                      onArchive: () => archive(id),
                      onRestore: () {},
                      onDelete: () => delete(id),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
