import 'package:drift/drift.dart';
import 'package:project2027/data/db/tables/base_columns.dart';

/// App settings as key/value pairs (theme, reminder time, day boundary...).
class Settings extends Table with BaseColumns {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {key},
  ];
}
