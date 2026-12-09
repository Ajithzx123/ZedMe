import 'package:flutter_test/flutter_test.dart';
import 'package:project2027/core/day.dart';
import 'package:project2027/domain/use_cases/progress_stats.dart';

ProgressStats stats({
  List<int> habits = const [1, 2, 3, 4],
  Map<int, List<DateTime>> done = const {},
  Map<DateTime, List<bool>> priorities = const {},
}) => ProgressStats(
  habitIds: habits,
  doneLogs: [
    for (final e in done.entries)
      for (final d in e.value) (e.key, dayKey(d)),
  ],
  priorities: [
    for (final e in priorities.entries)
      for (final p in e.value) (dayKey(e.key), p),
  ],
);

void main() {
  final d10 = DateTime(2026, 12, 10);
  final d11 = DateTime(2026, 12, 11);
  final d12 = DateTime(2026, 12, 12);
  final d13 = DateTime(2026, 12, 13);

  group('score', () {
    test('is zero with nothing logged and with no habits at all', () {
      expect(stats().score(d10), 0);
      expect(stats(habits: []).score(d10), 0);
    });

    test('counts habits and priorities together', () {
      final s = stats(
        done: {
          1: [d10],
          2: [d10],
        },
        priorities: {
          d10: [true, false],
        },
      );
      // 2 habits + 1 priority done, of 4 habits + 2 priorities.
      expect(s.score(d10), closeTo(3 / 6, 1e-9));
    });

    test('is one when everything is done', () {
      final s = stats(
        done: {
          for (final h in [1, 2, 3, 4]) h: [d10],
        },
        priorities: {
          d10: [true, true, true],
        },
      );
      expect(s.score(d10), 1);
    });

    test('ignores habits that are no longer active', () {
      final s = stats(
        habits: [1],
        done: {
          9: [d10],
          1: [d10],
        },
      );
      expect(s.doneCount(d10), 1);
      expect(s.score(d10), 1);
    });
  });

  group('streak', () {
    test('counts consecutive days ending today', () {
      final s = stats(
        done: {
          1: [d10, d11, d12],
        },
      );
      expect(s.streak(1, d12), 3);
    });

    test('keeps yesterday streak alive while today is unticked', () {
      final s = stats(
        done: {
          1: [d10, d11],
        },
      );
      expect(s.streak(1, d12), 2);
    });

    test('a gap breaks the streak', () {
      final s = stats(
        done: {
          1: [d10, d12],
        },
      );
      expect(s.streak(1, d12), 1);
      expect(s.streak(1, d13), 1);
    });

    test('is zero when neither today nor yesterday is done', () {
      final s = stats(
        done: {
          1: [d10],
        },
      );
      expect(s.streak(1, d13), 0);
    });

    test('respects notBefore', () {
      final s = stats(
        done: {
          1: [d10, d11, d12],
        },
      );
      expect(s.streak(1, d12, notBefore: d11), 2);
    });
  });

  group('countDone / rate', () {
    test('counts days inside the inclusive range', () {
      final s = stats(
        done: {
          1: [d10, d12, d13],
        },
      );
      expect(s.countDone(1, d10, d12), 2);
      expect(s.countDone(1, d11, d11), 0);
    });

    test('rate is done over possible', () {
      final s = stats(
        done: {
          1: [d10, d11],
          2: [d10],
        },
      );
      expect(s.rate([1, 2], d10, d11), closeTo(3 / 4, 1e-9));
    });

    test('rate is zero for empty groups and reversed ranges', () {
      final s = stats(
        done: {
          1: [d10],
        },
      );
      expect(s.rate([], d10, d11), 0);
      expect(s.rate([1], d11, d10), 0);
    });
  });
}
