/// What kind of day it is; selects which schedule template Today shows.
///
/// Weekdays default to [work], Saturday to [light] (working Saturday) and
/// Sunday to [recovery]. Any day can be overridden from Today.
enum DayType {
  work('Work day'),
  light('Light day'),
  recovery('Recovery day');

  const DayType(this.label);

  final String label;

  static DayType defaultFor(DateTime d) => switch (d.weekday) {
    DateTime.saturday => DayType.light,
    DateTime.sunday => DayType.recovery,
    _ => DayType.work,
  };

  static DayType? tryParse(String? name) {
    for (final t in DayType.values) {
      if (t.name == name) return t;
    }
    return null;
  }
}
