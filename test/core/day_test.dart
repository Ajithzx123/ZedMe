import 'package:flutter_test/flutter_test.dart';
import 'package:project2027/core/clock.dart';
import 'package:project2027/core/day.dart';

void main() {
  group('dayKey / parseDayKey', () {
    test('formats with zero padding', () {
      expect(dayKey(DateTime(2026, 12, 9)), '2026-12-09');
      expect(dayKey(DateTime(2027, 1, 8, 23, 59)), '2027-01-08');
    });

    test('round-trips', () {
      final d = DateTime(2027, 2, 28);
      expect(parseDayKey(dayKey(d)), d);
    });

    test('rejects malformed and impossible dates', () {
      expect(() => parseDayKey('2026-1-9'), throwsFormatException);
      expect(() => parseDayKey('hello'), throwsFormatException);
      expect(() => parseDayKey('2026-02-30'), throwsFormatException);
    });
  });

  group('logicalDay', () {
    test('before the boundary still belongs to yesterday', () {
      expect(logicalDay(DateTime(2026, 12, 10, 2, 59)), DateTime(2026, 12, 9));
      expect(logicalDay(DateTime(2026, 12, 10)), DateTime(2026, 12, 9));
    });

    test('at the boundary a new day starts', () {
      expect(logicalDay(DateTime(2026, 12, 10, 3)), DateTime(2026, 12, 10));
      expect(
        logicalDay(DateTime(2026, 12, 10, 23, 59)),
        DateTime(2026, 12, 10),
      );
    });

    test('crosses month and year boundaries', () {
      expect(logicalDay(DateTime(2027, 1, 1, 1)), DateTime(2026, 12, 31));
      expect(logicalDay(DateTime(2027, 3, 1, 2)), DateTime(2027, 2, 28));
    });

    test('custom boundary hour', () {
      expect(
        logicalDay(DateTime(2026, 12, 10, 4, 30), boundaryHour: 5),
        DateTime(2026, 12, 9),
      );
      expect(
        logicalDay(DateTime(2026, 12, 10, 1), boundaryHour: 0),
        DateTime(2026, 12, 10),
      );
    });
  });

  test('Clock.today uses the injected clock', () {
    final clock = FixedClock(DateTime(2026, 12, 10, 1));
    expect(clock.today(), DateTime(2026, 12, 9));
    clock.advance(const Duration(hours: 3));
    expect(clock.today(), DateTime(2026, 12, 10));
    clock.set(DateTime(2027));
    expect(clock.today(), DateTime(2026, 12, 31));
  });

  test('SystemClock returns roughly now', () {
    final diff = const SystemClock().now().difference(DateTime.now()).abs();
    expect(diff, lessThan(const Duration(seconds: 1)));
  });
}
