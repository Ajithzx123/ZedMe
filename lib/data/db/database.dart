import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:project2027/core/clock.dart';
import 'package:project2027/data/db/default_seed.dart';
import 'package:project2027/data/db/encryption.dart';
import 'package:project2027/data/db/tables/base_columns.dart';
import 'package:project2027/data/db/tables/phase1_tables.dart';
import 'package:project2027/data/db/tables/settings.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    Settings,
    Profile,
    Habits,
    HabitLogs,
    Priorities,
    ScheduleTemplates,
    ScheduleBlocks,
    DayOverrides,
    CheckIns,
    JournalEntries,
    Measurements,
    AuditLog,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(
    super.e, {
    this.clock = const SystemClock(),
    this.seedDefaults = true,
  });

  /// The production database: SQLCipher-encrypted, opened on a background
  /// isolate so queries never block the UI thread.
  factory AppDatabase.encrypted(DatabaseKey key, {Clock? clock}) => AppDatabase(
    driftDatabase(
      name: 'ascend',
      native: DriftNativeOptions(
        setup: (raw) => applyEncryptionKey(raw, key),
      ),
    ),
    clock: clock ?? const SystemClock(),
  );

  /// Source of timestamps for seeded rows.
  final Clock clock;

  /// Write the default habits and schedules when the file is created. Off for
  /// the large-data seeder, which writes its own history.
  final bool seedDefaults;

  /// Bump with every schema change; add a snapshot in `drift_schemas/` and a
  /// migration test. Never edit a released migration. Version 1 has not been
  /// released, so Phase 1 tables are part of it.
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      if (seedDefaults) await writeDefaultSeed(this, clock);
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
