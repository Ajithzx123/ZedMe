import 'package:meta/meta.dart';
import 'package:project2027/core/day.dart';
import 'package:project2027/domain/models/habit.dart';
import 'package:project2027/domain/models/pillar.dart';

/// Priorities completed vs total on one day.
@immutable
class PriorityCount {
  const PriorityCount(this.done, this.total);

  final int done;
  final int total;

  @override
  bool operator ==(Object other) =>
      other is PriorityCount && other.done == done && other.total == total;

  @override
  int get hashCode => Object.hash(done, total);
}

/// One day of a [WeeklyScorecard].
@immutable
class DayScore {
  const DayScore(this.day, this.score);

  final DateTime day;
  final double score;

  @override
  bool operator ==(Object other) =>
      other is DayScore && other.day == day && other.score == score;

  @override
  int get hashCode => Object.hash(day, score);
}

/// A Monday-to-Sunday summary.
@immutable
class WeeklyScorecard {
  const WeeklyScorecard({
    required this.start,
    required this.days,
    required this.averageScore,
    required this.perfectDays,
    required this.habitDaysDone,
    required this.targetsMet,
  });

  final DateTime start;

  /// Always seven entries; days outside the plan or in the future score 0.
  final List<DayScore> days;

  /// Mean score over the days that count (started and not in the future).
  final double averageScore;
  final int perfectDays;

  /// Days done this week per habit id.
  final Map<String, int> habitDaysDone;

  /// Habits whose weekly target was reached.
  final int targetsMet;
}

/// Pure calculations over recorded activity. No AI, no guessing: every number
/// comes from what was actually logged.
///
/// Only active (non-archived) habits count towards scores and rates, so
/// archiving a habit never drags history down. `planStart` is the first day of
/// the plan; days before it never count against the user.
class ProgressStats {
  ProgressStats({
    required Iterable<Habit> habits,
    required Map<String, Set<String>> doneByDay,
    Map<String, PriorityCount> prioritiesByDay = const {},
    DateTime? planStart,
  }) : habits = habits.where((h) => !h.archived).toList(),
       _done = doneByDay,
       _priorities = prioritiesByDay,
       _planStart = planStart == null ? null : dateOnly(planStart);

  final List<Habit> habits;
  final Map<String, Set<String>> _done;
  final Map<String, PriorityCount> _priorities;
  final DateTime? _planStart;

  bool isDone(String habitId, DateTime day) =>
      _done[dayKey(day)]?.contains(habitId) ?? false;

  /// How many active habits were done on [day].
  int doneCount(DateTime day) => habits.where((h) => isDone(h.id, day)).length;

  /// Share of the day's habits and priorities completed, 0..1.
  double score(DateTime day) {
    final p = _priorities[dayKey(day)] ?? const PriorityCount(0, 0);
    final total = habits.length + p.total;
    if (total == 0) return 0;
    return (doneCount(day) + p.done) / total;
  }

  /// Consecutive done days ending [today]. If [today] isn't ticked yet the
  /// streak ending yesterday still counts, because the day isn't over.
  int streak(String habitId, DateTime today) {
    var d = dateOnly(today);
    if (!isDone(habitId, d)) d = addDays(d, -1);
    var n = 0;
    while (isDone(habitId, d) && !_beforePlan(d)) {
      n++;
      d = addDays(d, -1);
    }
    return n;
  }

  /// Days in [from]..[to] (inclusive) on which the habit was done.
  int countDone(String habitId, DateTime from, DateTime to) {
    var n = 0;
    for (var d = dateOnly(from); !d.isAfter(to); d = addDays(d, 1)) {
      if (isDone(habitId, d)) n++;
    }
    return n;
  }

  /// Completion rate of [ids] over [from]..[to], 0..1. Days before the plan
  /// started are skipped; returns 0 when nothing counts.
  double rate(Iterable<String> ids, DateTime from, DateTime to) {
    final list = ids.toList();
    var start = dateOnly(from);
    if (_planStart != null && start.isBefore(_planStart)) start = _planStart;
    final end = dateOnly(to);
    if (list.isEmpty || start.isAfter(end)) return 0;
    final days = daysBetween(start, end) + 1;
    var done = 0;
    for (final id in list) {
      done += countDone(id, start, end);
    }
    return done / (list.length * days);
  }

  /// Completion rate per pillar. A pillar with no active habits is absent.
  Map<Pillar, double> pillarRates(DateTime from, DateTime to) {
    final out = <Pillar, double>{};
    for (final pillar in Pillar.values) {
      final ids = habits.where((h) => h.pillar == pillar).map((h) => h.id);
      if (ids.isNotEmpty) out[pillar] = rate(ids, from, to);
    }
    return out;
  }

  /// The week (Monday start) containing [anyDay]. Days after [today] and days
  /// before the plan started are scored 0 and excluded from the average.
  WeeklyScorecard weeklyScorecard(DateTime anyDay, {required DateTime today}) {
    final start = weekStart(anyDay);
    final last = dateOnly(today);
    final days = <DayScore>[];
    var counted = 0;
    var sum = 0.0;
    var perfect = 0;
    for (var i = 0; i < 7; i++) {
      final d = addDays(start, i);
      final counts = !d.isAfter(last) && !_beforePlan(d);
      final s = counts ? score(d) : 0.0;
      days.add(DayScore(d, s));
      if (counts) {
        counted++;
        sum += s;
        if (s >= 1) perfect++;
      }
    }
    final end = addDays(start, 6);
    final done = {
      for (final h in habits) h.id: countDone(h.id, start, end),
    };
    return WeeklyScorecard(
      start: start,
      days: days,
      averageScore: counted == 0 ? 0 : sum / counted,
      perfectDays: perfect,
      habitDaysDone: done,
      targetsMet: habits
          .where((h) => done[h.id]! >= h.targetDaysPerWeek)
          .length,
    );
  }

  bool _beforePlan(DateTime d) => _planStart != null && d.isBefore(_planStart);
}
