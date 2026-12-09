import 'package:drift/drift.dart';
import 'package:project2027/core/clock.dart';
import 'package:project2027/data/db/database.dart';
import 'package:project2027/data/db/tables/base_columns.dart';
import 'package:project2027/domain/models/measurement.dart';

/// Body measurements (weight, waist...).
class BodyRepository {
  BodyRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  int get _nowMs => _clock.now().toUtc().millisecondsSinceEpoch;

  /// Measurements of [kind] in the inclusive range, oldest first (chart order).
  Stream<List<Measurement>> watch(String kind, String from, String to) =>
      (_db.select(_db.measurements)
            ..where(
              (m) =>
                  m.kind.equals(kind) &
                  m.day.isBiggerOrEqualValue(from) &
                  m.day.isSmallerOrEqualValue(to) &
                  m.deletedAt.isNull(),
            )
            ..orderBy([(m) => OrderingTerm.asc(m.day)]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                Measurement(
                  id: r.id,
                  day: r.day,
                  kind: r.kind,
                  value: r.value,
                ),
            ],
          );

  Future<void> add(String day, String kind, int hundredths) {
    final now = _nowMs;
    return _db
        .into(_db.measurements)
        .insert(
          MeasurementsCompanion.insert(
            day: day,
            kind: kind,
            value: hundredths,
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Future<void> delete(String id) =>
      (_db.update(_db.measurements)..where((m) => m.id.equals(id))).write(
        MeasurementsCompanion(
          deletedAt: Value(_nowMs),
          updatedAt: Value(_nowMs),
          syncState: const Value(SyncState.pending),
        ),
      );
}
