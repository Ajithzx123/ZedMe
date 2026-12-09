import 'package:flutter_test/flutter_test.dart';
import 'package:project2027/core/clock.dart';
import 'package:project2027/core/day.dart';
import 'package:project2027/domain/models/habit.dart';
import 'package:project2027/domain/models/pillar.dart';
import 'package:project2027/domain/use_cases/progress_stats.dart';

Habit habit(
  String id, {
  Pillar pillar = Pillar.body,
  bool archived = false,
  int target = 7,
}) => Habit(
  id: id,
  title: id,
  pillar: pillar,
  sortOrder: 0,
  archived: archived,
  targetDaysPerWeek: target,
);

/// done: habit id -> days it was done.
ProgressStats stats({
  List<Habit>? habits,
  Map<String, List<DateTime>> done = const {},
  Map<DateTime, PriorityCount> priorities = const {},
  DateTime? planStart,
}) {
  final byDay = <String, Set<String>>{};
  for (final e in done.entries) {
    for (final d in e.value) {
      byDay.putIfAbsent(dayKey(d), () => {}).add(e.key);
    }
  }
  return ProgressStats(
    habits: habits ?? [habit('a'), habit('b'), habit('c'), habit('d')],
    doneByDay: byDay,
    prioritiesByDay: {
      for (final e in priorities.entries) dayKey(e.key): e.value,
    },
    planStart: planStart,
  );
}

void main() {
  final d10 = DateTime(2026, 12, 10); // Thursday
  final d11 = DateTime(2026, 12, 11);
  final d12 = DateTime(2026, 12, 12);
  final d13 = DateTime(2026, 12, 13);
  List<DateTime> run(DateTime from, int n) => [
    for (var i = 0; i < n; i++) addDays(from, i),
  ];

  group('score', () {
    test('is zero with nothing logged and with no habits at all', () {
      expect(stats().score(d10), 0);
      expect(stats(habits: []).score(d10), 0);
    });

    test('counts habits and priorities together', () {
      final s = stats(
        done: {
          'a': [d10],
          'b': [d10],
        },
        priorities: {d10: const PriorityCount(1, 2)},
      );
      expect(s.doneCount(d10), 2);
      expect(s.score(d10), closeTo(3 / 6, 1e-9));
    });

    test('is 1 when everything is done', () {
      final s = stats(
        done: {
          for (final id in ['a', 'b', 'c', 'd']) id: [d10],
        },
        priorities: {d10: const PriorityCount(3, 3)},
      );
      expect(s.score(d10), 1);
    });

    test('archived habits do not count', () {
      final s = stats(
        habits: [habit('a'), habit('b', archived: true)],
        done: {
          'a': [d10],
        },
      );
      expect(s.habits.map((h) => h.id), ['a']);
      expect(s.score(d10), 1);
    });
  });

  group('streak', () {
    test('counts consecutive days ending today', () {
      final s = stats(done: {'a': run(d10, 3)});
      expect(s.streak('a', d12), 3);
    });

    test('keeps yesterday streak while today is not ticked yet', () {
      final s = stats(done: {'a': run(d10, 2)});
      expect(s.streak('a', d12), 2);
    });

    test('a gap breaks it', () {
      final s = stats(
        done: {
          'a': [d10, d12, d13],
        },
      );
      expect(s.streak('a', d13), 2);
    });

    test('is zero when neither today nor yesterday is done', () {
      final s = stats(
        done: {
          'a': [d10],
        },
      );
      expect(s.streak('a', d13), 0);
      expect(s.streak('missing', d13), 0);
    });

    test('does not run back past the plan start', () {
      final s = stats(
        done: {'a': run(DateTime(2026, 12, 5), 8)},
        planStart: d10,
      );
      expect(s.streak('a', d12), 3);
    });

    test('is exact across a daylight-saving change', () {
      final s = stats(
        done: {'a': run(DateTime(2026, 3, 27), 5)},
      );
      expect(s.streak('a', DateTime(2026, 3, 31)), 5);
    });
  });

  group('rate and pillar rates', () {
    test('rate over a range', () {
      final s = stats(
        done: {
          'a': run(d10, 2),
          'b': [d10],
        },
      );
      expect(s.countDone('a', d10, d13), 2);
      expect(s.rate(['a', 'b'], d10, d11), closeTo(3 / 4, 1e-9));
    });

    test('is zero for no ids, a reversed range or a range before the plan', () {
      final s = stats(done: {'a': run(d10, 2)}, planStart: d12);
      expect(s.rate([], d10, d11), 0);
      expect(s.rate(['a'], d11, d10), 0);
      expect(s.rate(['a'], d10, d11), 0);
    });

    test('skips days before the plan started', () {
      final s = stats(done: {'a': run(d12, 2)}, planStart: d12);
      expect(s.rate(['a'], d10, d13), 1);
    });

    test('per pillar, omitting pillars without habits', () {
      final s = stats(
        habits: [
          habit('a'),
          habit('b', pillar: Pillar.career),
          habit('c', pillar: Pillar.career),
        ],
        done: {
          'a': run(d10, 2),
          'b': [d10],
        },
      );
      final r = s.pillarRates(d10, d11);
      expect(r[Pillar.body], 1);
      expect(r[Pillar.career], closeTo(1 / 4, 1e-9));
      expect(r.containsKey(Pillar.trading), false);
    });
  });

  group('weekly scorecard', () {
    test('summarises a full week', () {
      final s = stats(
        habits: [habit('a', target: 3), habit('b')],
        done: {
          'a': run(DateTime(2026, 12, 7), 7),
          'b': run(DateTime(2026, 12, 7), 2),
        },
      );
      final w = s.weeklyScorecard(d10, today: DateTime(2026, 12, 13));
      expect(w.start, DateTime(2026, 12, 7));
      expect(w.days, hasLength(7));
      expect(w.perfectDays, 2);
      expect(w.averageScore, closeTo((2 + 5 * 0.5) / 7, 1e-9));
      expect(w.habitDaysDone, {'a': 7, 'b': 2});
      expect(w.targetsMet, 1);
    });

    test('future days and days before the plan are excluded', () {
      final s = stats(
        habits: [habit('a')],
        done: {
          'a': [d10, d11],
        },
        planStart: d10,
      );
      final w = s.weeklyScorecard(d12, today: d11);
      expect(w.averageScore, 1);
      expect(w.perfectDays, 2);
      expect(w.days.first.score, 0);
      expect(w.days.last.score, 0);
    });

    test('is empty before anything counts', () {
      final w = stats(planStart: d13).weeklyScorecard(d10, today: d10);
      expect(w.averageScore, 0);
      expect(w.perfectDays, 0);
    });
  });

  group('day boundary (3 AM)', () {
    test('2 AM still belongs to the previous day', () {
      final s = stats(
        done: {
          'a': [d10],
        },
      );
      final clock = FixedClock(DateTime(2026, 12, 11, 2));
      expect(clock.today(), d10);
      expect(s.isDone('a', clock.today()), true);
      clock.set(DateTime(2026, 12, 11, 3));
      expect(clock.today(), d11);
      expect(s.streak('a', clock.today()), 1);
    });
  });

  group('value types and day helpers', () {
    test('equality', () {
      expect(const PriorityCount(1, 2), const PriorityCount(1, 2));
      expect(
        const PriorityCount(1, 2).hashCode,
        const PriorityCount(1, 2).hashCode,
      );
      expect(const PriorityCount(1, 2) == const PriorityCount(2, 2), false);
      expect(DayScore(d10, 1), DayScore(d10, 1));
      expect(DayScore(d10, 1).hashCode, DayScore(d10, 1).hashCode);
      expect(DayScore(d10, 1) == DayScore(d10, 0), false);
    });

    test('weekStart, addDays and daysBetween', () {
      expect(weekStart(DateTime(2026, 12, 13)), DateTime(2026, 12, 7));
      expect(weekStart(DateTime(2026, 12, 7, 23)), DateTime(2026, 12, 7));
      expect(addDays(DateTime(2026, 12, 31), 1), DateTime(2027));
      expect(daysBetween(DateTime(2026, 3), DateTime(2026, 4)), 31);
      expect(daysBetween(d11, d10), -1);
    });
  });
}
