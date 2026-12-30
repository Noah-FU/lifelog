// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'price_dao.dart';

// ignore_for_file: type=lint
mixin _$PriceDaoMixin on DatabaseAccessor<AppDatabase> {
  $ProductsTable get products => attachedDatabase.products;
  $PriceRecordsTable get priceRecords => attachedDatabase.priceRecords;
  PriceDaoManager get managers => PriceDaoManager(this);
}

class PriceDaoManager {
  final _$PriceDaoMixin _db;
  PriceDaoManager(this._db);
  $$ProductsTableTableManager get products =>
      $$ProductsTableTableManager(_db.attachedDatabase, _db.products);
  $$PriceRecordsTableTableManager get priceRecords =>
      $$PriceRecordsTableTableManager(_db.attachedDatabase, _db.priceRecords);
}
