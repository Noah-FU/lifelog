import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/providers/settings_provider.dart';
import '../features/events/presentation/pages/event_detail_page.dart';
import '../features/events/presentation/pages/event_editor_page.dart';
import '../features/events/presentation/pages/events_page.dart';
import '../features/events/presentation/pages/record_editor_page.dart';
import '../features/prices/presentation/pages/price_record_editor_page.dart';
import '../features/prices/presentation/pages/prices_page.dart';
import '../features/prices/presentation/pages/product_detail_page.dart';
import '../features/prices/presentation/pages/product_editor_page.dart';
import '../features/settings/presentation/pages/settings_page.dart';
import '../features/shopping/presentation/pages/archived_lists_page.dart';
import '../features/shopping/presentation/pages/item_editor_page.dart';
import '../features/shopping/presentation/pages/list_detail_page.dart';
import '../features/shopping/presentation/pages/list_editor_page.dart';
import '../features/shopping/presentation/pages/shopping_page.dart';

/// Route paths for the full PRD page inventory (§3.2).
/// Paths marked "Phase 2/3/4" are registered as their pages are implemented.
abstract final class AppRoutes {
  static const String events = '/events';
  static const String shopping = '/shopping';
  static const String prices = '/prices';
  static const String settings = '/settings';

  // Phase 2: E-02, E-03, E-04
  static String eventDetail(String id) => '/events/$id';
  static String eventEditor([String? id]) => id == null ? '/events/new' : '/events/$id/edit';
  static String recordEditor(String eventId, [String? recordId]) =>
      recordId == null
          ? '/events/$eventId/records/new'
          : '/events/$eventId/records/$recordId/edit';

  // Phase 3: S-02, S-03, S-04
  static const String archivedLists = '/shopping/archived';
  static String listDetail(String id) => '/shopping/lists/$id';
  static String listEditor([String? id]) =>
      id == null ? '/shopping/lists/new' : '/shopping/lists/$id/edit';
  static String itemEditor(String listId, [String? itemId]) => itemId == null
      ? '/shopping/lists/$listId/items/new'
      : '/shopping/lists/$listId/items/$itemId/edit';

  // Phase 4: P-02, P-03, P-04
  static String productDetail(String id) => '/prices/products/$id';
  static String productEditor([String? id]) =>
      id == null ? '/prices/products/new' : '/prices/products/$id/edit';
  static String priceRecordEditor(String productId, [String? recordId]) =>
      recordId == null
          ? '/prices/products/$productId/prices/new'
          : '/prices/products/$productId/prices/$recordId/edit';
}

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.events,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.events,
                builder: (context, state) => const EventsPage(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) => const EventEditorPage(),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => EventDetailPage(
                      eventId: state.pathParameters['id']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) => EventEditorPage(
                          eventId: state.pathParameters['id']!,
                        ),
                      ),
                      GoRoute(
                        path: 'records/new',
                        builder: (context, state) => RecordEditorPage(
                          eventId: state.pathParameters['id']!,
                        ),
                      ),
                      GoRoute(
                        path: 'records/:recordId/edit',
                        builder: (context, state) => RecordEditorPage(
                          eventId: state.pathParameters['id']!,
                          recordId: state.pathParameters['recordId'],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.shopping,
                builder: (context, state) => const ShoppingPage(),
                routes: [
                  GoRoute(
                    path: 'archived',
                    builder: (context, state) => const ArchivedListsPage(),
                  ),
                  GoRoute(
                    path: 'lists/new',
                    builder: (context, state) => const ListEditorPage(),
                  ),
                  GoRoute(
                    path: 'lists/:id',
                    builder: (context, state) => ListDetailPage(
                      listId: state.pathParameters['id']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) => ListEditorPage(
                          listId: state.pathParameters['id']!,
                        ),
                      ),
                      GoRoute(
                        path: 'items/new',
                        builder: (context, state) => ItemEditorPage(
                          listId: state.pathParameters['id']!,
                        ),
                      ),
                      GoRoute(
                        path: 'items/:itemId/edit',
                        builder: (context, state) => ItemEditorPage(
                          listId: state.pathParameters['id']!,
                          itemId: state.pathParameters['itemId'],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.prices,
                builder: (context, state) => const PricesPage(),
                routes: [
                  GoRoute(
                    path: 'products/new',
                    builder: (context, state) => const ProductEditorPage(),
                  ),
                  GoRoute(
                    path: 'products/:id',
                    builder: (context, state) => ProductDetailPage(
                      productId: state.pathParameters['id']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) => ProductEditorPage(
                          productId: state.pathParameters['id']!,
                        ),
                      ),
                      GoRoute(
                        path: 'prices/new',
                        builder: (context, state) => PriceRecordEditorPage(
                          productId: state.pathParameters['id']!,
                        ),
                      ),
                      GoRoute(
                        path: 'prices/:recordId/edit',
                        builder: (context, state) => PriceRecordEditorPage(
                          productId: state.pathParameters['id']!,
                          recordId: state.pathParameters['recordId'],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsPage(),
      ),
    ],
  );
});

class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.schedule_outlined),
            selectedIcon: const Icon(Icons.schedule),
            label: strings.tabEvents,
          ),
          NavigationDestination(
            icon: const Icon(Icons.shopping_bag_outlined),
            selectedIcon: const Icon(Icons.shopping_bag),
            label: strings.tabShopping,
          ),
          NavigationDestination(
            icon: const Icon(Icons.price_change_outlined),
            selectedIcon: const Icon(Icons.price_change),
            label: strings.tabPrices,
          ),
        ],
      ),
    );
  }
}
