import 'package:drift/drift.dart';
import 'package:project2027/core/clock.dart';
import 'package:project2027/core/day.dart';
import 'package:project2027/data/db/database.dart';
import 'package:project2027/domain/models/day_type.dart';
import 'package:project2027/domain/models/pillar.dart';

/// Defaults written once, in `onCreate` (PLAN §5.4). Source of truth for the
/// content: `docs/PHASE-1-SEED-REFERENCE.md`.
const defaultHabits = <(String, Pillar)>[
  ('Woke up on schedule', Pillar.body),
  ('Workout or recovery done', Pillar.body),
  ('Nutrition and hydration targets', Pillar.body),
  ('Focused technical learning', Pillar.career),
  ('Followed trading rules (or no-trade)', Pillar.trading),
  ('Read and daily review', Pillar.life),
  ('In bed on schedule', Pillar.body),
];

/// (startMinute, endMinute or null, title, pillar or null)
typedef SeedBlock = (int, int?, String, Pillar?);

int _m(int h, [int min = 0]) => h * 60 + min;

final defaultSchedules = <DayType, List<SeedBlock>>{
  DayType.work: [
    (_m(5, 45), null, 'Wake up', Pillar.body),
    (_m(6), _m(7, 15), 'Gym', Pillar.body),
    (_m(7, 15), _m(8, 30), 'Shower, breakfast, prep', null),
    (_m(8, 30), _m(9), 'Commute', null),
    (_m(9, 30), _m(18, 45), 'Office (trading checks on breaks)', Pillar.career),
    (_m(19, 15), _m(19, 45), 'Return home', null),
    (_m(19, 45), _m(20, 30), 'Dinner and time with girlfriend', Pillar.life),
    (_m(20, 30), _m(21, 30), 'Full-stack and AI learning', Pillar.career),
    (_m(21, 30), _m(22), 'Reading, review, prepare tomorrow', Pillar.life),
    (_m(22, 15), null, 'Sleep', Pillar.body),
  ],
  DayType.light: [
    (_m(5, 45), null, 'Wake up', Pillar.body),
    (_m(7), _m(7, 20), 'Walk', Pillar.body),
    (_m(9, 30), _m(18, 45), 'Office', Pillar.career),
    (_m(19, 45), _m(21), 'Quality time', Pillar.life),
    (_m(21), _m(21, 30), 'Review expenses', Pillar.finance),
    (_m(22, 15), null, 'Sleep', Pillar.body),
  ],
  DayType.recovery: [
    (_m(7), null, 'Wake up', Pillar.body),
    (_m(7, 30), _m(8, 10), 'Morning walk', Pillar.body),
    (_m(10), _m(11, 30), 'Weekly meal prep', Pillar.body),
    (_m(11, 30), _m(12, 30), 'Clean room', Pillar.life),
    (_m(15), _m(16), 'Personal project', Pillar.career),
    (_m(18), _m(19), 'Weekly review', Pillar.life),
    (_m(22, 15), null, 'Sleep', Pillar.body),
  ],
};

/// Writes the default habits, schedules and profile.
Future<void> writeDefaultSeed(AppDatabase db, Clock clock) async {
  final now = clock.now().toUtc().millisecondsSinceEpoch;
  await db.batch((b) {
    b.insert(
      db.profile,
      ProfileCompanion.insert(
        startDay: dayKey(logicalDay(clock.now())),
        createdAt: now,
        updatedAt: now,
      ),
    );
    for (var i = 0; i < defaultHabits.length; i++) {
      final (title, pillar) = defaultHabits[i];
      b.insert(
        db.habits,
        HabitsCompanion.insert(
          title: title,
          pillar: pillar.name,
          sortOrder: i,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  });

  for (final entry in defaultSchedules.entries) {
    final template = await db
        .into(db.scheduleTemplates)
        .insertReturning(
          ScheduleTemplatesCompanion.insert(
            dayType: entry.key.name,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.batch((b) {
      for (var i = 0; i < entry.value.length; i++) {
        final (start, end, title, pillar) = entry.value[i];
        b.insert(
          db.scheduleBlocks,
          ScheduleBlocksCompanion.insert(
            templateId: template.id,
            startMinute: start,
            endMinute: Value(end),
            title: title,
            pillar: Value(pillar?.name),
            sortOrder: i,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    });
  }
}
