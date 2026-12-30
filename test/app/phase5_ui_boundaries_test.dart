import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifelog/core/database/app_database.dart';
import 'package:lifelog/core/l10n/app_strings.dart';
import 'package:lifelog/core/providers/database_provider.dart';
import 'package:lifelog/core/utils/id.dart';
import 'package:lifelog/data/repositories/shopping_repository.dart';
import 'package:lifelog/features/shopping/presentation/pages/item_editor_page.dart';
import 'package:lifelog/features/shopping/presentation/pages/list_detail_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Phase 5 UI-level boundary regressions (PRD §10.2, §5.5, §13.4): pages are
/// pumped directly against a real in-memory database, without going through
/// GoRouter navigation, so the checks stay deterministic under fake async.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const strings = AppStrings(AppLanguage.en);
  final now = DateTime.utc(2026, 12, 25, 3, 0);

  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> pumpPage(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: page),
      ),
    );
    await settle(tester);
  }

  testWidgets('archived list stays readable but exposes no edit affordances',
      (tester) async {
    final repository = ShoppingRepository(db);
    final listId = await repository.createList(name: 'Old Grocery', now: now);
    await repository.addItem(
      listId: listId,
      name: 'Rice',
      currency: 'USD',
      now: now,
    );
    await repository.archiveList(listId, now: now);

    await pumpPage(tester, ListDetailPage(listId: listId));

    expect(find.text('Old Grocery'), findsOneWidget);
    expect(find.text('Rice'), findsOneWidget);
    expect(find.text(strings.archivedBanner), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byTooltip(strings.edit), findsNothing);
    expect(find.byTooltip(strings.restore), findsOneWidget);
    // The only checkbox belongs to the item and is disabled while archived.
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).onChanged, isNull);
  });

  testWidgets('S-04 rejects a non-positive quantity without writing a row',
      (tester) async {
    final listId = newId();
    await db.shoppingDao.insertList(
      ShoppingListsCompanion.insert(
        id: listId,
        name: 'Grocery',
        createdAt: now,
        updatedAt: now,
      ),
    );

    await pumpPage(tester, ItemEditorPage(listId: listId));

    // Form order is stable: name (0), quantity (1), unit, prices, note.
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Rice');
    await tester.enterText(fields.at(1), '0');
    await tester.tap(find.byType(FilledButton));
    await settle(tester);

    expect(find.text(strings.quantityInvalid), findsOneWidget);
    final items = await tester
        .runAsync<List<ShoppingItem>>(() => db.shoppingDao.watchItems(listId).first);
    expect(items ?? const <ShoppingItem>[], isEmpty);

  });
}
