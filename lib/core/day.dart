import 'package:project2027/core/clock.dart';

/// Default hour at which a new "logical day" starts.
///
/// Ticking a habit at 1 AM still belongs to the previous day, because the
/// person is still living that day. Configurable later in Profile.
const int defaultDayBoundaryHour = 3;

/// Days are stored as `yyyy-MM-dd` strings in local time so a logged habit
/// never moves to another day because of time zones.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Inverse of [dayKey]. Throws [FormatException] on malformed input.
DateTime parseDayKey(String key) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(key);
  if (match == null) throw FormatException('Not a day key', key);
  final date = DateTime(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
  );
  if (dayKey(date) != key) throw FormatException('Not a real date', key);
  return date;
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// The logical day for [moment]: before [boundaryHour] it is still yesterday.
DateTime logicalDay(
  DateTime moment, {
  int boundaryHour = defaultDayBoundaryHour,
}) {
  assert(boundaryHour >= 0 && boundaryHour < 24, 'boundaryHour is 0..23');
  final shifted = moment.subtract(Duration(hours: boundaryHour));
  return dateOnly(shifted);
}

extension ClockDay on Clock {
  /// Today's logical day.
  DateTime today({int boundaryHour = defaultDayBoundaryHour}) =>
      logicalDay(now(), boundaryHour: boundaryHour);
}

/// [d] moved by [days] calendar days. Unlike `add(Duration(days: n))` this is
/// safe across daylight-saving changes.
DateTime addDays(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);

/// Monday of the week containing [d].
DateTime weekStart(DateTime d) =>
    addDays(dateOnly(d), -(d.weekday - DateTime.monday));

/// Whole calendar days from [a] to [b] (negative if [b] is earlier). Uses UTC
/// dates so daylight-saving shifts never change the count.
int daysBetween(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
