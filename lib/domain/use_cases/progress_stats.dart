import 'package:project2027/core/day.dart';

/// Pure calculations over recorded activity. No AI, no guessing:
/// every number comes from what was actually logged.
class ProgressStats {
  ProgressStats({
    required this.habitIds,
    required Iterable<(int habitId, String day)> doneLogs,
    required Iterable<(String day, bool done)> priorities,
  }) {
    for (final (id, day) in doneLogs) {
      _done.putIfAbsent(day, () => {}).add(id);
    }
    for (final (day, done) in priorities) {
      final p = _prio.putIfAbsent(day, () => [0, 0]);
      p[1]++;
      if (done) p[0]++;
    }
  }

  final List<int> habitIds;
  final Map<String, Set<int>> _done = {};
  final Map<String, List<int>> _prio = {}; // day -> [done, total]

  bool isDone(int habitId, DateTime d) =>
      _done[dayKey(d)]?.contains(habitId) ?? false;

  int doneCount(DateTime d) => habitIds.where((id) => isDone(id, d)).length;

  /// Share of today's habits and priorities completed, 0..1.
  double score(DateTime d) {
    final p = _prio[dayKey(d)] ?? const [0, 0];
    final total = habitIds.length + p[1];
    if (total == 0) return 0;
    return (doneCount(d) + p[0]) / total;
  }

  /// Consecutive completed days ending today; if today isn't ticked yet,
  /// the streak ending yesterday still counts (the day isn't over).
  int streak(int habitId, DateTime today, {DateTime? notBefore}) {
    var d = dateOnly(today);
    if (!isDone(habitId, d)) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (isDone(habitId, d) &&
        (notBefore == null || !d.isBefore(notBefore))) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  /// Days in [from, to] on which the habit was done.
  int countDone(int habitId, DateTime from, DateTime to) {
    var n = 0;
    for (
      var d = dateOnly(from);
      !d.isAfter(to);
      d = d.add(const Duration(days: 1))
    ) {
      if (isDone(habitId, d)) n++;
    }
    return n;
  }

  /// Completion rate for a group of habits over [from, to], 0..1.
  double rate(Iterable<int> ids, DateTime from, DateTime to) {
    final list = ids.toList();
    if (list.isEmpty) return 0;
    final days = dateOnly(to).difference(dateOnly(from)).inDays + 1;
    if (days <= 0) return 0;
    var done = 0;
    for (final id in list) {
      done += countDone(id, from, to);
    }
    return done / (list.length * days);
  }
}
