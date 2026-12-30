import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'converters.dart';
import 'dao/event_dao.dart';
import 'dao/price_dao.dart';
import 'dao/shopping_dao.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// Local-first SQLite database (PRD §8.3, §9).
/// Keep the injectable constructor so unit tests can use an in-memory database.
@DriftDatabase(
  tables: [
    Events,
    EventRecords,
    ShoppingLists,
    ShoppingItems,
    Products,
    PriceRecords,
  ],
  daos: [EventDao, ShoppingDao, PriceDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  AppDatabase.defaults() : super(driftDatabase(name: 'lifelog'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await customStatement(
            'CREATE INDEX idx_event_records_event_time '
            'ON event_records (event_id, record_time DESC, id)',
          );
          await customStatement(
            'CREATE INDEX idx_shopping_lists_status_updated '
            'ON shopping_lists (status, updated_at DESC, id)',
          );
          await customStatement(
            'CREATE INDEX idx_shopping_items_list_status '
            'ON shopping_items (list_id, status, created_at ASC, id)',
          );
          await customStatement(
            'CREATE INDEX idx_price_records_product_spec_date '
            'ON price_records '
            '(product_id, specification_snapshot, record_date DESC, record_time DESC, id)',
          );
          await customStatement(
            'CREATE UNIQUE INDEX idx_price_records_source_item '
            'ON price_records (source_shopping_item_id) '
            'WHERE source_shopping_item_id IS NOT NULL',
          );
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
