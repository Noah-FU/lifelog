import 'package:drift/drift.dart';

/// Stores DateTime as UTC epoch milliseconds (absolute time, timezone safe).
class UtcTimeConverter extends TypeConverter<DateTime, int> {
  const UtcTimeConverter();

  @override
  DateTime fromSql(int databaseValue) =>
      DateTime.fromMillisecondsSinceEpoch(databaseValue, isUtc: true);

  @override
  int toSql(DateTime structuredValue) =>
      structuredValue.toUtc().millisecondsSinceEpoch;
}
