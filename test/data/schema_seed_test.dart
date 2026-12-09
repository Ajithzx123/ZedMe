import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project2027/core/clock.dart';
import 'package:project2027/core/day.dart';
import 'package:project2027/data/db/database.dart';
import 'package:project2027/data/db/default_seed.dart';
import 'package:project2027/data/db/large_seed.dart';
import 'package:project2027/domain/models/day_type.dart';

void main() {
  final clock = FixedClock(DateTime(2026, 12, 10, 9));
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory(), clock: clock));
  tearDown(() => db.close());

  test('onCreate seeds 7 habits in order, profile and 3 templates', () async {
    final habits = await (db.select(
      db.habits,
    )..orderBy([(h) => OrderingTerm.asc(h.sortOrder)])).get();
    expect(habits.map((h) => h.title), defaultHabits.map((h) => h.$1));
    expect(habits.every((h) => h.syncState == 1 && h.deletedAt == null), true);

    final profile = await db.select(db.profile).getSingle();
    expect(profile.startDay, '2026-12-10');

    final templates = await db.select(db.scheduleTemplates).get();
    expect(templates.map((t) => t.dayType).toSet(), {
      for (final t in DayType.values) t.name,
    });
    final blocks = await db.select(db.scheduleBlocks).get();
    expect(
      blocks.length,
      defaultSchedules.values.fold<int>(0, (n, l) => n + l.length),
    );
  });

  test('habit tick is unique per habit and day', () async {
    final habit = (await db.select(db.habits).get()).first;
    Future<void> tick() => db
        .into(db.habitLogs)
        .insert(
          HabitLogsCompanion.insert(
            habitId: habit.id,
            day: '2026-12-10',
            createdAt: 1,
            updatedAt: 1,
          ),
        );
    await tick();
    await expectLater(tick(), throwsA(isA<Exception>()));
  });

  test('seedDefaults: false leaves tables empty', () async {
    final empty = AppDatabase(
      NativeDatabase.memory(),
      clock: clock,
      seedDefaults: false,
    );
    addTearDown(empty.close);
    expect(await empty.select(empty.habits).get(), isEmpty);
  });

  test('3-year seed: UI-path queries stay under 10 ms', () async {
    final end = DateTime(2026, 12, 10);
    await seedLargeHistory(db, endDay: end);

    final rows = await (db.select(
      db.habitLogs,
    )..where((l) => l.day.equals(dayKey(end)))).get();
    expect(rows, isNotEmpty);

    Future<int> time(Future<void> Function() q) async {
      await q(); // warm
      final sw = Stopwatch()..start();
      await q();
      return sw.elapsedMilliseconds;
    }

    final from = dayKey(end.subtract(const Duration(days: 29)));
    final today = dayKey(end);
    final queries = <String, Future<void> Function()>{
      'habit_logs one day': () => (db.select(
        db.habitLogs,
      )..where((l) => l.day.equals(today))).get(),
      'habit_logs 30 days': () =>
          (db.select(
                db.habitLogs,
              )..where(
                (l) =>
                    l.day.isBiggerOrEqualValue(from) &
                    l.day.isSmallerOrEqualValue(today),
              ))
              .get(),
      'priorities one day': () => (db.select(
        db.priorities,
      )..where((p) => p.day.equals(today))).get(),
      'check_in one day': () => (db.select(
        db.checkIns,
      )..where((c) => c.day.equals(today))).get(),
    };
    for (final e in queries.entries) {
      expect(await time(e.value), lessThan(10), reason: e.key);
    }
  });
}
