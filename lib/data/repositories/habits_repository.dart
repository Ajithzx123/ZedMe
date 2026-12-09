import 'package:drift/drift.dart';
import 'package:project2027/core/clock.dart';
import 'package:project2027/data/db/database.dart';
import 'package:project2027/data/db/tables/base_columns.dart';
import 'package:project2027/domain/models/habit.dart';
import 'package:project2027/domain/models/pillar.dart';

/// Habits and their daily ticks.
class HabitsRepository {
  HabitsRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  int get _nowMs => _clock.now().toUtc().millisecondsSinceEpoch;

  Habit _map(HabitRow r) => Habit(
    id: r.id,
    title: r.title,
    pillar: Pillar.parse(r.pillar),
    targetDaysPerWeek: r.targetDaysPerWeek,
    sortOrder: r.sortOrder,
    archived: r.archivedAt != null,
  );

  /// Habits in checklist order. Archived ones only when [includeArchived].
  Stream<List<Habit>> watch({bool includeArchived = false}) {
    final q = _db.select(_db.habits)
      ..where(
        (h) =>
            h.deletedAt.isNull() &
            (includeArchived ? const Constant(true) : h.archivedAt.isNull()),
      )
      ..orderBy([(h) => OrderingTerm.asc(h.sortOrder)]);
    return q.watch().map((rows) => rows.map(_map).toList());
  }

  Future<Habit> add({
    required String title,
    required Pillar pillar,
    int targetDaysPerWeek = 7,
  }) async {
    final maxOrder = _db.habits.sortOrder.max();
    final top = await (_db.selectOnly(
      _db.habits,
    )..addColumns([maxOrder])).map((r) => r.read(maxOrder)).getSingle();
    final now = _nowMs;
    final row = await _db
        .into(_db.habits)
        .insertReturning(
          HabitsCompanion.insert(
            title: title.trim(),
            pillar: pillar.name,
            targetDaysPerWeek: Value(targetDaysPerWeek.clamp(1, 7)),
            sortOrder: (top ?? -1) + 1,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return _map(row);
  }

  Future<void> update(Habit h) =>
      (_db.update(_db.habits)..where((r) => r.id.equals(h.id))).write(
        HabitsCompanion(
          title: Value(h.title.trim()),
          pillar: Value(h.pillar.name),
          targetDaysPerWeek: Value(h.targetDaysPerWeek.clamp(1, 7)),
          archivedAt: Value(h.archived ? _nowMs : null),
          updatedAt: Value(_nowMs),
          syncState: const Value(SyncState.pending),
        ),
      );

  /// Rewrites `sortOrder` to match [orderedIds].
  Future<void> reorder(List<String> orderedIds) => _db.transaction(() async {
    final now = _nowMs;
    for (var i = 0; i < orderedIds.length; i++) {
      await (_db.update(
        _db.habits,
      )..where((r) => r.id.equals(orderedIds[i]))).write(
        HabitsCompanion(
          sortOrder: Value(i),
          updatedAt: Value(now),
          syncState: const Value(SyncState.pending),
        ),
      );
    }
  });

  /// Ids of habits done on [day].
  Stream<Set<String>> watchDone(String day) =>
      (_db.select(_db.habitLogs)..where(
            (l) =>
                l.day.equals(day) & l.done.equals(true) & l.deletedAt.isNull(),
          ))
          .watch()
          .map((rows) => {for (final r in rows) r.habitId});

  /// Done habit ids per day for the inclusive range. Bounded by dates.
  Future<Map<String, Set<String>>> doneInRange(String from, String to) async {
    final rows =
        await (_db.select(_db.habitLogs)..where(
              (l) =>
                  l.day.isBiggerOrEqualValue(from) &
                  l.day.isSmallerOrEqualValue(to) &
                  l.done.equals(true) &
                  l.deletedAt.isNull(),
            ))
            .get();
    final out = <String, Set<String>>{};
    for (final r in rows) {
      (out[r.day] ??= {}).add(r.habitId);
    }
    return out;
  }

  /// Ticks or un-ticks [habitId] on [day]. One row per (habit, day).
  Future<void> setDone(String habitId, String day, {required bool done}) {
    final now = _nowMs;
    return _db
        .into(_db.habitLogs)
        .insert(
          HabitLogsCompanion.insert(
            habitId: habitId,
            day: day,
            done: Value(done),
            createdAt: now,
            updatedAt: now,
          ),
          onConflict: DoUpdate(
            (_) => HabitLogsCompanion(
              done: Value(done),
              updatedAt: Value(now),
              deletedAt: const Value(null),
              syncState: const Value(SyncState.pending),
            ),
            target: [_db.habitLogs.habitId, _db.habitLogs.day],
          ),
        );
  }
}
