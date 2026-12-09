import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:project2027/data/db/encryption.dart';
import 'package:project2027/data/db/tables/base_columns.dart';
import 'package:project2027/data/db/tables/settings.dart';

part 'database.g.dart';

@DriftDatabase(tables: [Settings])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// The production database: SQLCipher-encrypted, opened on a background
  /// isolate so queries never block the UI thread.
  factory AppDatabase.encrypted(DatabaseKey key) => AppDatabase(
    driftDatabase(
      name: 'ascend',
      native: DriftNativeOptions(
        setup: (raw) => applyEncryptionKey(raw, key),
      ),
    ),
  );

  /// Bump with every schema change; add a snapshot in `drift_schemas/` and a
  /// migration test. Never edit a released migration.
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
