import 'dart:math';

import 'package:drift/drift.dart';
import 'package:project2027/core/day.dart';
import 'package:project2027/data/db/database.dart';

/// Fills [db] with synthetic history so performance budgets can be checked
/// against realistic volume (PLAN §11: 3 years of data).
///
/// Deterministic for a given [seed]. Requires the default seed to exist, since
/// it ticks the seeded habits. Writes nothing real: titles are generic.
Future<void> seedLargeHistory(
  AppDatabase db, {
  required DateTime endDay,
  int days = 365 * 3,
  int seed = 2027,
}) async {
  final rng = Random(seed);
  final habits = await db.select(db.habits).get();
  final nowMs = endDay.toUtc().millisecondsSinceEpoch;

  await db.batch((b) {
    for (var i = 0; i < days; i++) {
      final day = dayKey(endDay.subtract(Duration(days: i)));
      for (final h in habits) {
        if (rng.nextDouble() < 0.75) {
          b.insert(
            db.habitLogs,
            HabitLogsCompanion.insert(
              habitId: h.id,
              day: day,
              createdAt: nowMs,
              updatedAt: nowMs,
            ),
          );
        }
      }
      for (var p = 0; p < 3; p++) {
        b.insert(
          db.priorities,
          PrioritiesCompanion.insert(
            day: day,
            title: 'Priority ${p + 1}',
            sortOrder: p,
            done: Value(rng.nextBool()),
            createdAt: nowMs,
            updatedAt: nowMs,
          ),
        );
      }
      b.insert(
        db.checkIns,
        CheckInsCompanion.insert(
          day: day,
          mood: Value(1 + rng.nextInt(5)),
          energy: Value(1 + rng.nextInt(5)),
          wakeMinute: Value(345 + rng.nextInt(30)),
          createdAt: nowMs,
          updatedAt: nowMs,
        ),
      );
      if (i % 7 == 0) {
        b.insert(
          db.measurements,
          MeasurementsCompanion.insert(
            day: day,
            kind: 'weight',
            value: 7000 + rng.nextInt(800),
            createdAt: nowMs,
            updatedAt: nowMs,
          ),
        );
      }
    }
  });
}
