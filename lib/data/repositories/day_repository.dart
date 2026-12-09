import 'package:drift/drift.dart';
import 'package:project2027/core/clock.dart';
import 'package:project2027/core/day.dart';
import 'package:project2027/data/db/database.dart';
import 'package:project2027/data/db/tables/base_columns.dart';
import 'package:project2027/domain/models/day_plan.dart';
import 'package:project2027/domain/models/day_type.dart';
import 'package:project2027/domain/models/pillar.dart';

/// Everything about one day: priorities, schedule, day type, check-in.
class DayRepository {
  DayRepository(this._db, this._clock);

  /// At most this many priorities per day.
  static const maxPriorities = 3;

  final AppDatabase _db;
  final Clock _clock;

  int get _nowMs => _clock.now().toUtc().millisecondsSinceEpoch;

  // Priorities ---------------------------------------------------------------

  Priority _priority(PriorityRow r) => Priority(
    id: r.id,
    day: r.day,
    title: r.title,
    done: r.done,
    sortOrder: r.sortOrder,
  );

  Stream<List<Priority>> watchPriorities(String day) =>
      (_db.select(_db.priorities)
            ..where((p) => p.day.equals(day) & p.deletedAt.isNull())
            ..orderBy([(p) => OrderingTerm.asc(p.sortOrder)]))
          .watch()
          .map((rows) => rows.map(_priority).toList());

  /// Adds a priority; returns null when the day already has [maxPriorities]
  /// or [title] is blank.
  Future<Priority?> addPriority(String day, String title) async {
    final text = title.trim();
    if (text.isEmpty) return null;
    final existing = await (_db.select(
      _db.priorities,
    )..where((p) => p.day.equals(day) & p.deletedAt.isNull())).get();
    if (existing.length >= maxPriorities) return null;
    final now = _nowMs;
    final row = await _db
        .into(_db.priorities)
        .insertReturning(
          PrioritiesCompanion.insert(
            day: day,
            title: text,
            sortOrder: existing.length,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return _priority(row);
  }

  Future<void> setPriorityDone(String id, {required bool done}) =>
      _touchPriority(id, PrioritiesCompanion(done: Value(done)));

  Future<void> renamePriority(String id, String title) =>
      _touchPriority(id, PrioritiesCompanion(title: Value(title.trim())));

  Future<void> deletePriority(String id) =>
      _touchPriority(id, PrioritiesCompanion(deletedAt: Value(_nowMs)));

  Future<void> _touchPriority(String id, PrioritiesCompanion change) =>
      (_db.update(_db.priorities)..where((p) => p.id.equals(id))).write(
        change.copyWith(
          updatedAt: Value(_nowMs),
          syncState: const Value(SyncState.pending),
        ),
      );

  // Day type and schedule ----------------------------------------------------

  /// The override for [day], else the weekday default.
  Stream<DayType> watchDayType(String day) =>
      (_db.select(_db.dayOverrides)
            ..where((o) => o.day.equals(day) & o.deletedAt.isNull()))
          .watchSingleOrNull()
          .map(
            (o) =>
                DayType.tryParse(o?.dayType) ??
                DayType.defaultFor(parseDayKey(day)),
          );

  Future<void> setDayType(String day, DayType type) {
    final now = _nowMs;
    return _db
        .into(_db.dayOverrides)
        .insert(
          DayOverridesCompanion.insert(
            day: day,
            dayType: type.name,
            createdAt: now,
            updatedAt: now,
          ),
          onConflict: DoUpdate(
            (_) => DayOverridesCompanion(
              dayType: Value(type.name),
              updatedAt: Value(now),
              deletedAt: const Value(null),
              syncState: const Value(SyncState.pending),
            ),
            target: [_db.dayOverrides.day],
          ),
        );
  }

  Stream<DaySchedule> watchSchedule(DayType type) {
    final q =
        _db.select(_db.scheduleBlocks).join([
            innerJoin(
              _db.scheduleTemplates,
              _db.scheduleTemplates.id.equalsExp(_db.scheduleBlocks.templateId),
            ),
          ])
          ..where(
            _db.scheduleTemplates.dayType.equals(type.name) &
                _db.scheduleBlocks.deletedAt.isNull(),
          )
          ..orderBy([OrderingTerm.asc(_db.scheduleBlocks.startMinute)]);
    return q.watch().map(
      (rows) => DaySchedule(
        dayType: type,
        blocks: [
          for (final r in rows)
            () {
              final b = r.readTable(_db.scheduleBlocks);
              return ScheduleBlock(
                id: b.id,
                startMinute: b.startMinute,
                endMinute: b.endMinute,
                title: b.title,
                pillar: b.pillar == null ? null : Pillar.parse(b.pillar!),
              );
            }(),
        ],
      ),
    );
  }

  // Check-in -----------------------------------------------------------------

  Stream<CheckIn?> watchCheckIn(String day) =>
      (_db.select(_db.checkIns)
            ..where((c) => c.day.equals(day) & c.deletedAt.isNull()))
          .watchSingleOrNull()
          .map(
            (c) => c == null
                ? null
                : CheckIn(
                    id: c.id,
                    day: c.day,
                    mood: c.mood,
                    energy: c.energy,
                    wakeMinute: c.wakeMinute,
                    wentWell: c.wentWell,
                    challenge: c.challenge,
                    improvement: c.improvement,
                  ),
          );

  /// Saves the check-in for [CheckIn.day]; editing later overwrites it.
  Future<void> saveCheckIn(CheckIn c) {
    final now = _nowMs;
    return _db
        .into(_db.checkIns)
        .insert(
          CheckInsCompanion.insert(
            day: c.day,
            mood: Value(c.mood),
            energy: Value(c.energy),
            wakeMinute: Value(c.wakeMinute),
            wentWell: Value(c.wentWell),
            challenge: Value(c.challenge),
            improvement: Value(c.improvement),
            createdAt: now,
            updatedAt: now,
          ),
          onConflict: DoUpdate(
            (_) => CheckInsCompanion(
              mood: Value(c.mood),
              energy: Value(c.energy),
              wakeMinute: Value(c.wakeMinute),
              wentWell: Value(c.wentWell),
              challenge: Value(c.challenge),
              improvement: Value(c.improvement),
              updatedAt: Value(now),
              deletedAt: const Value(null),
              syncState: const Value(SyncState.pending),
            ),
            target: [_db.checkIns.day],
          ),
        );
  }
}
