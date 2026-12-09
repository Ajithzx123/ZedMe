import 'package:flutter_test/flutter_test.dart';
import 'package:project2027/domain/models/day_type.dart';
import 'package:project2027/domain/models/pillar.dart';

void main() {
  group('DayType', () {
    test('defaults by weekday', () {
      // 7 Dec 2026 is a Monday.
      expect(DayType.defaultFor(DateTime(2026, 12, 7)), DayType.work);
      expect(DayType.defaultFor(DateTime(2026, 12, 11)), DayType.work);
      expect(DayType.defaultFor(DateTime(2026, 12, 12)), DayType.light);
      expect(DayType.defaultFor(DateTime(2026, 12, 13)), DayType.recovery);
    });

    test('tryParse accepts known names only', () {
      expect(DayType.tryParse('light'), DayType.light);
      expect(DayType.tryParse('holiday'), isNull);
      expect(DayType.tryParse(null), isNull);
    });
  });

  group('Pillar', () {
    test('has the six areas in order', () {
      expect(
        Pillar.values.map((p) => p.label),
        ['Body', 'Mind', 'Career', 'Trading', 'Finance', 'Life'],
      );
    });

    test('parse falls back instead of crashing on unknown values', () {
      expect(Pillar.parse('trading'), Pillar.trading);
      expect(Pillar.parse('from-the-future'), Pillar.mind);
    });
  });
}
