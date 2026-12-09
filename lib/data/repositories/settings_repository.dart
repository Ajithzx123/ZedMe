import 'package:drift/drift.dart';
import 'package:project2027/core/clock.dart';
import 'package:project2027/data/db/database.dart';
import 'package:project2027/data/db/tables/base_columns.dart';

/// Typed access to key/value settings. The reference implementation of the
/// conventions every repository follows: timestamps from the injected
/// [Clock], writes mark rows `pending` for sync, deletes are soft.
class SettingsRepository {
  SettingsRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  int get _nowMs => _clock.now().toUtc().millisecondsSinceEpoch;

  /// Emits the current value and every later change. Null when unset.
  Stream<String?> watch(String key) =>
      (_db.select(_db.settings)
            ..where((s) => s.key.equals(key) & s.deletedAt.isNull()))
          .watchSingleOrNull()
          .map((row) => row?.value);

  Future<String?> read(String key) => watch(key).first;

  /// Inserts or updates [key]. An update keeps `id` and `createdAt`.
  Future<void> write(String key, String value) {
    final now = _nowMs;
    return _db
        .into(_db.settings)
        .insert(
          SettingsCompanion.insert(
            key: key,
            value: value,
            createdAt: now,
            updatedAt: now,
          ),
          onConflict: DoUpdate(
            (_) => SettingsCompanion(
              value: Value(value),
              updatedAt: Value(now),
              deletedAt: const Value(null),
              syncState: const Value(SyncState.pending),
            ),
            target: [_db.settings.key],
          ),
        );
  }

  /// Soft delete: the row stays so the deletion can sync.
  Future<void> delete(String key) =>
      (_db.update(_db.settings)..where((s) => s.key.equals(key))).write(
        SettingsCompanion(
          deletedAt: Value(_nowMs),
          updatedAt: Value(_nowMs),
          syncState: const Value(SyncState.pending),
        ),
      );
}
