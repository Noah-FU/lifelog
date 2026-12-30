import 'package:drift/drift.dart';

import 'converters.dart';

/// PRD §9.1 — A user-defined event (e.g. Drink water, Workout).
class Events extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 40)();
  TextColumn get icon => text().withDefault(const Constant('water_drop'))();
  TextColumn get color => text().withDefault(const Constant('#4F8EF7'))();
  TextColumn get description => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer().map(const UtcTimeConverter())();
  IntColumn get updatedAt => integer().map(const UtcTimeConverter())();
  IntColumn get deletedAt =>
      integer().map(const UtcTimeConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// PRD §9.2 — One occurrence of an event.
class EventRecords extends Table {
  TextColumn get id => text()();
  TextColumn get eventId =>
      text().references(Events, #id, onDelete: KeyAction.cascade)();
  IntColumn get recordTime => integer().map(const UtcTimeConverter())();
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer().map(const UtcTimeConverter())();
  IntColumn get updatedAt => integer().map(const UtcTimeConverter())();

  @override
  Set<Column> get primaryKey => {id};
}

/// PRD §9.3 — A shopping list.
class ShoppingLists extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 60)();
  TextColumn get description => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('active'))();
  IntColumn get createdAt => integer().map(const UtcTimeConverter())();
  IntColumn get updatedAt => integer().map(const UtcTimeConverter())();
  IntColumn get archivedAt =>
      integer().map(const UtcTimeConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// PRD §9.4 — A shopping item with purchase-time snapshots.
/// Prices are stored as integer minor units; quantity is a Decimal string.
class ShoppingItems extends Table {
  TextColumn get id => text()();
  TextColumn get listId =>
      text().references(ShoppingLists, #id, onDelete: KeyAction.cascade)();
  TextColumn get productId => text()
      .nullable()
      .references(Products, #id, onDelete: KeyAction.setNull)();
  TextColumn get nameSnapshot => text()();
  TextColumn get specificationSnapshot => text().nullable()();
  TextColumn get quantity => text().withDefault(const Constant('1'))();
  TextColumn get unit => text().nullable()();
  IntColumn get estimatedUnitPriceMinor => integer().nullable()();
  IntColumn get actualUnitPriceMinor => integer().nullable()();
  TextColumn get currency => text()();
  TextColumn get note => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('to_buy'))();
  IntColumn get completedAt =>
      integer().map(const UtcTimeConverter()).nullable()();
  IntColumn get createdAt => integer().map(const UtcTimeConverter())();
  IntColumn get updatedAt => integer().map(const UtcTimeConverter())();

  @override
  Set<Column> get primaryKey => {id};
}

/// PRD §9.5 — Independent product profile, soft-deletable.
class Products extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get imagePath => text().nullable()();
  TextColumn get brand => text().nullable()();
  TextColumn get specification => text().nullable()();
  TextColumn get category => text().nullable()();
  TextColumn get defaultUnit => text().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get createdAt => integer().map(const UtcTimeConverter())();
  IntColumn get updatedAt => integer().map(const UtcTimeConverter())();
  IntColumn get deletedAt =>
      integer().map(const UtcTimeConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// PRD §9.6 — Manual price history for a product.
/// [recordDate] is a local calendar date (YYYY-MM-DD) so it never drifts
/// across timezone changes; [recordTime] is an absolute UTC instant for
/// deterministic ordering when multiple records share the same day.
class PriceRecords extends Table {
  TextColumn get id => text()();
  TextColumn get productId =>
      text().references(Products, #id, onDelete: KeyAction.cascade)();
  IntColumn get priceMinor => integer()();
  TextColumn get currency => text()();
  TextColumn get recordDate => text()();
  IntColumn get recordTime => integer().map(const UtcTimeConverter())();
  TextColumn get store => text().nullable()();
  TextColumn get quantity => text().nullable()();
  TextColumn get specificationSnapshot =>
      text().withDefault(const Constant(''))();
  TextColumn get note => text().nullable()();
  TextColumn get sourceShoppingItemId => text().nullable()();
  IntColumn get createdAt => integer().map(const UtcTimeConverter())();
  IntColumn get updatedAt => integer().map(const UtcTimeConverter())();

  @override
  Set<Column> get primaryKey => {id};
}
