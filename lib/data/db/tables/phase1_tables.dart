import 'package:drift/drift.dart';
import 'package:project2027/data/db/tables/base_columns.dart';

/// The single person using the app. One live row.
class Profile extends Table with BaseColumns {
  TextColumn get displayName => text().withDefault(const Constant(''))();

  /// First day of the plan, `yyyy-MM-dd`. Drives "Day N".
  TextColumn get startDay => text()();
}

/// A thing to do every day (or `targetDaysPerWeek` days a week).
@DataClassName('HabitRow')
class Habits extends Table with BaseColumns {
  TextColumn get title => text()();

  /// `Pillar.name`.
  TextColumn get pillar => text()();
  IntColumn get targetDaysPerWeek => integer().withDefault(const Constant(7))();
  IntColumn get sortOrder => integer()();

  /// Archived habits keep their history but leave the checklist.
  IntColumn get archivedAt => integer().nullable()();
}

/// One tick of a habit on a day. Unique per (habit, day).
@TableIndex(name: 'habit_logs_day', columns: {#day})
class HabitLogs extends Table with BaseColumns {
  TextColumn get habitId => text().references(Habits, #id)();
  TextColumn get day => text()();
  BoolColumn get done => boolean().withDefault(const Constant(true))();

  @override
  List<Set<Column>> get uniqueKeys => [
    {habitId, day},
  ];
}

/// The up-to-three things that matter today.
@TableIndex(name: 'priorities_day', columns: {#day})
@DataClassName('PriorityRow')
class Priorities extends Table with BaseColumns {
  TextColumn get day => text()();
  TextColumn get title => text()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer()();
}

/// One template per `DayType`.
class ScheduleTemplates extends Table with BaseColumns {
  /// `DayType.name`.
  TextColumn get dayType => text()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {dayType},
  ];
}

/// A block of the day. Times are minutes from midnight.
@TableIndex(name: 'schedule_blocks_template', columns: {#templateId})
@DataClassName('ScheduleBlockRow')
class ScheduleBlocks extends Table with BaseColumns {
  TextColumn get templateId => text().references(ScheduleTemplates, #id)();
  IntColumn get startMinute => integer()();

  /// Null for a point in time such as "wake up".
  IntColumn get endMinute => integer().nullable()();
  TextColumn get title => text()();

  /// Optional `Pillar.name`.
  TextColumn get pillar => text().nullable()();
  IntColumn get sortOrder => integer()();
}

/// Overrides the default day type for one date.
class DayOverrides extends Table with BaseColumns {
  TextColumn get day => text()();
  TextColumn get dayType => text()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {day},
  ];
}

/// The evening check-in. One per day.
@DataClassName('CheckInRow')
class CheckIns extends Table with BaseColumns {
  TextColumn get day => text()();
  IntColumn get mood => integer().nullable()();
  IntColumn get energy => integer().nullable()();

  /// Minutes from midnight.
  IntColumn get wakeMinute => integer().nullable()();
  TextColumn get wentWell => text().withDefault(const Constant(''))();
  TextColumn get challenge => text().withDefault(const Constant(''))();
  TextColumn get improvement => text().withDefault(const Constant(''))();

  @override
  List<Set<Column>> get uniqueKeys => [
    {day},
  ];
}

/// Free journal entries (check-ins appear in the timeline separately).
@TableIndex(name: 'journal_entries_day', columns: {#day})
@DataClassName('JournalEntryRow')
class JournalEntries extends Table with BaseColumns {
  TextColumn get day => text()();

  /// reflection, gratitude or free.
  TextColumn get kind => text().withDefault(const Constant('free'))();
  TextColumn get body => text()();
}

/// A body measurement. `value` is in hundredths of the unit (7250 = 72.50 kg),
/// so no floating point is stored.
@TableIndex(name: 'measurements_kind_day', columns: {#kind, #day})
@DataClassName('MeasurementRow')
class Measurements extends Table with BaseColumns {
  TextColumn get day => text()();

  /// weight, waist, ...
  TextColumn get kind => text()();
  IntColumn get value => integer()();
}

/// What happened, never the content: entity name, id and action only.
@TableIndex(name: 'audit_log_at', columns: {#at})
class AuditLog extends Table with BaseColumns {
  IntColumn get at => integer()();
  TextColumn get action => text()();
  TextColumn get entity => text()();
  TextColumn get entityId => text()();
}
