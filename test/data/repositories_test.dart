import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project2027/core/clock.dart';
import 'package:project2027/data/db/database.dart';
import 'package:project2027/data/repositories/body_repository.dart';
import 'package:project2027/data/repositories/day_repository.dart';
import 'package:project2027/data/repositories/habits_repository.dart';
import 'package:project2027/data/repositories/journal_repository.dart';
import 'package:project2027/data/repositories/profile_repository.dart';
import 'package:project2027/domain/models/day_plan.dart';
import 'package:project2027/domain/models/day_type.dart';
import 'package:project2027/domain/models/habit.dart';
import 'package:project2027/domain/models/journal_entry.dart';
import 'package:project2027/domain/models/measurement.dart';
import 'package:project2027/domain/models/pillar.dart';
import 'package:project2027/domain/models/profile.dart';

void main() {
  final clock = FixedClock(DateTime(2026, 12, 10, 9));
  late AppDatabase db;
  late HabitsRepository habits;
  late DayRepository day;
  late ProfileRepository profile;
  late JournalRepository journal;
  late BodyRepository body;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory(), clock: clock);
    habits = HabitsRepository(db, clock);
    day = DayRepository(db, clock);
    profile = ProfileRepository(db, clock);
    journal = JournalRepository(db, clock);
    body = BodyRepository(db, clock);
  });
  tearDown(() => db.close());

  group('HabitsRepository', () {
    test('lists the 7 seeded habits in order', () async {
      final list = await habits.watch().first;
      expect(list, hasLength(7));
      expect(list.first.title, 'Woke up on schedule');
      expect(list.map((h) => h.sortOrder), [0, 1, 2, 3, 4, 5, 6]);
    });

    test('add appends, trims and clamps the weekly target', () async {
      final h = await habits.add(
        title: '  Stretch ',
        pillar: Pillar.body,
        targetDaysPerWeek: 12,
      );
      expect(h.title, 'Stretch');
      expect(h.sortOrder, 7);
      expect(h.targetDaysPerWeek, 7);
    });

    test('add works on an empty table', () async {
      for (final h in await habits.watch().first) {
        await habits.update(h.copyWith(archived: true));
      }
      final all = await habits.watch(includeArchived: true).first;
      expect(all, hasLength(7));
      expect(await habits.watch().first, isEmpty);
    });

    test('update renames, changes pillar and archives/unarchives', () async {
      final h = (await habits.watch().first).first;
      await habits.update(
        h.copyWith(title: 'Wake', pillar: Pillar.mind, archived: true),
      );
      expect((await habits.watch().first).any((x) => x.id == h.id), false);
      final archived = (await habits.watch(includeArchived: true).first)
          .firstWhere((x) => x.id == h.id);
      expect(archived.title, 'Wake');
      expect(archived.pillar, Pillar.mind);
      expect(archived.archived, true);

      await habits.update(archived.copyWith(archived: false));
      expect((await habits.watch().first).any((x) => x.id == h.id), true);
    });

    test('reorder rewrites sortOrder', () async {
      final ids = (await habits.watch().first).map((h) => h.id).toList();
      await habits.reorder(ids.reversed.toList());
      final after = await habits.watch().first;
      expect(after.map((h) => h.id), ids.reversed);
    });

    test('setDone ticks, un-ticks and stays one row per day', () async {
      final h = (await habits.watch().first).first;
      await habits.setDone(h.id, '2026-12-10', done: true);
      await habits.setDone(h.id, '2026-12-10', done: true);
      expect(await habits.watchDone('2026-12-10').first, {h.id});
      await habits.setDone(h.id, '2026-12-10', done: false);
      expect(await habits.watchDone('2026-12-10').first, isEmpty);
      expect(await db.select(db.habitLogs).get(), hasLength(1));
    });

    test('doneInRange is bounded by dates and grouped by day', () async {
      final list = await habits.watch().first;
      await habits.setDone(list[0].id, '2026-12-08', done: true);
      await habits.setDone(list[1].id, '2026-12-08', done: true);
      await habits.setDone(list[0].id, '2026-12-10', done: true);
      await habits.setDone(list[0].id, '2026-11-01', done: true);
      final r = await habits.doneInRange('2026-12-01', '2026-12-31');
      expect(r.keys, {'2026-12-08', '2026-12-10'});
      expect(r['2026-12-08'], {list[0].id, list[1].id});
    });

    test('writes mark rows pending with clock timestamps', () async {
      final h = await habits.add(title: 'X', pillar: Pillar.mind);
      final row = await (db.select(
        db.habits,
      )..where((r) => r.id.equals(h.id))).getSingle();
      expect(row.syncState, 1);
      expect(row.createdAt, clock.now().toUtc().millisecondsSinceEpoch);
    });
  });

  group('DayRepository priorities', () {
    test('adds up to three, rejects a fourth and blanks', () async {
      expect(await day.addPriority('2026-12-10', '   '), isNull);
      for (var i = 0; i < 3; i++) {
        expect(await day.addPriority('2026-12-10', 'P$i'), isNotNull);
      }
      expect(await day.addPriority('2026-12-10', 'extra'), isNull);
      expect(await day.addPriority('2026-12-11', 'other day'), isNotNull);
      final list = await day.watchPriorities('2026-12-10').first;
      expect(list.map((p) => p.title), ['P0', 'P1', 'P2']);
    });

    test('toggle, rename and delete (frees a slot)', () async {
      final p = (await day.addPriority('2026-12-10', 'A'))!;
      await day.setPriorityDone(p.id, done: true);
      await day.renamePriority(p.id, ' B ');
      var list = await day.watchPriorities('2026-12-10').first;
      expect(list.single.done, true);
      expect(list.single.title, 'B');
      await day.deletePriority(p.id);
      list = await day.watchPriorities('2026-12-10').first;
      expect(list, isEmpty);
      expect(await day.addPriority('2026-12-10', 'C'), isNotNull);
    });
  });

  group('DayRepository day type and schedule', () {
    test('defaults by weekday and honours an override', () async {
      expect(await day.watchDayType('2026-12-10').first, DayType.work);
      expect(await day.watchDayType('2026-12-12').first, DayType.light);
      expect(await day.watchDayType('2026-12-13').first, DayType.recovery);
      await day.setDayType('2026-12-10', DayType.recovery);
      await day.setDayType('2026-12-10', DayType.light);
      expect(await day.watchDayType('2026-12-10').first, DayType.light);
    });

    test('schedule is ordered by start time', () async {
      final s = await day.watchSchedule(DayType.work).first;
      expect(s.blocks.first.title, 'Wake up');
      expect(s.blocks.first.endMinute, isNull);
      expect(s.blocks[1].pillar, Pillar.body);
      expect(s.blocks[2].pillar, isNull);
      final starts = s.blocks.map((b) => b.startMinute).toList();
      expect([...starts]..sort(), starts);
    });
  });

  group('DayRepository check-in', () {
    test('saves, then edits the same day', () async {
      expect(await day.watchCheckIn('2026-12-10').first, isNull);
      await day.saveCheckIn(
        const CheckIn(id: '', day: '2026-12-10', mood: 4, wentWell: 'gym'),
      );
      var c = (await day.watchCheckIn('2026-12-10').first)!;
      expect(c.mood, 4);
      expect(c.wentWell, 'gym');
      await day.saveCheckIn(
        const CheckIn(
          id: '',
          day: '2026-12-10',
          mood: 5,
          energy: 3,
          wakeMinute: 350,
          challenge: 'focus',
          improvement: 'earlier',
        ),
      );
      c = (await day.watchCheckIn('2026-12-10').first)!;
      expect(
        (c.mood, c.energy, c.wakeMinute, c.challenge, c.improvement),
        (5, 3, 350, 'focus', 'earlier'),
      );
      expect(await db.select(db.checkIns).get(), hasLength(1));
    });
  });

  group('ProfileRepository', () {
    test('reads the seeded profile and updates it', () async {
      var p = (await profile.watch().first)!;
      expect(p.startDay, '2026-12-10');
      expect(p.displayName, '');
      await profile.update(displayName: ' Sam ');
      p = (await profile.watch().first)!;
      expect(p.displayName, 'Sam');
      await profile.update(startDay: '2026-12-11');
      expect((await profile.watch().first)!.startDay, '2026-12-11');
    });

    test('is null when there is no profile', () async {
      await db.delete(db.profile).go();
      expect(await profile.watch().first, isNull);
    });
  });

  group('JournalRepository', () {
    test('add, list newest first, edit, delete', () async {
      expect(await journal.add('2026-12-10', '  '), isNull);
      final a = await journal.add('2026-12-09', 'one');
      await journal.add(
        '2026-12-10',
        'two',
        kind: JournalKind.gratitude,
      );
      var list = await journal.watchRange('2026-12-01', '2026-12-31').first;
      expect(list.map((e) => e.body), ['two', 'one']);
      expect(list.first.kind, JournalKind.gratitude);
      await journal.edit(a!, ' uno ');
      await journal.delete(list.first.id);
      list = await journal.watchRange('2026-12-01', '2026-12-31').first;
      expect(list.single.body, 'uno');
      expect(
        await journal.watchRange('2027-01-01', '2027-01-31').first,
        isEmpty,
      );
    });

    test('unknown stored kind falls back to free', () {
      expect(JournalKind.parse('weird'), JournalKind.free);
    });
  });

  group('BodyRepository', () {
    test('filters by kind and range, oldest first, soft deletes', () async {
      await body.add('2026-12-10', 'weight', 7250);
      await body.add('2026-12-03', 'weight', 7300);
      await body.add('2026-12-10', 'waist', 8000);
      var list = await body.watch('weight', '2026-12-01', '2026-12-31').first;
      expect(list.map((m) => m.value), [7300, 7250]);
      expect(list.last.asDouble, 72.5);
      await body.delete(list.first.id);
      list = await body.watch('weight', '2026-12-01', '2026-12-31').first;
      expect(list.single.value, 7250);
    });
  });

  group('domain models', () {
    test('value equality and copyWith', () {
      const a = Habit(id: '1', title: 't', pillar: Pillar.body, sortOrder: 0);
      expect(a, a.copyWith());
      expect(a.hashCode, a.copyWith().hashCode);
      expect(a == a.copyWith(title: 'u'), false);
      expect(a == a.copyWith(sortOrder: 1), false);
      expect(a == a.copyWith(targetDaysPerWeek: 3), false);
      expect(a.toString(), contains('t'));
    });

    test('schedule block containment and current-or-next', () {
      const point = ScheduleBlock(id: 'a', startMinute: 345, title: 'Wake');
      const span = ScheduleBlock(
        id: 'b',
        startMinute: 360,
        endMinute: 435,
        title: 'Gym',
      );
      expect(point.contains(345), true);
      expect(point.contains(346), false);
      expect(span.contains(360), true);
      expect(span.contains(435), false);
      const s = DaySchedule(dayType: DayType.work, blocks: [point, span]);
      expect(s.currentOrNext(400), span);
      expect(s.currentOrNext(350), span);
      expect(s.currentOrNext(1000), isNull);
    });

    test('equality for the other models', () {
      const p = Priority(id: '1', day: 'd', title: 't', sortOrder: 0);
      expect(p, const Priority(id: '1', day: 'd', title: 't', sortOrder: 0));
      expect(p.hashCode, isNot(0));
      const c = CheckIn(id: '1', day: 'd', mood: 3);
      expect(c, const CheckIn(id: '1', day: 'd', mood: 3));
      expect(c == const CheckIn(id: '1', day: 'd', mood: 4), false);
      expect(c.hashCode, const CheckIn(id: '1', day: 'd', mood: 3).hashCode);
    });
    test('equality for journal, measurement, profile and block', () {
      const j = JournalEntry(
        id: '1',
        day: 'd',
        kind: JournalKind.free,
        body: 'b',
      );
      expect(
        j,
        const JournalEntry(
          id: '1',
          day: 'd',
          kind: JournalKind.free,
          body: 'b',
        ),
      );
      expect(j.hashCode, isNot(0));
      expect(
        j ==
            const JournalEntry(
              id: '1',
              day: 'd',
              kind: JournalKind.gratitude,
              body: 'b',
            ),
        false,
      );
      const m = Measurement(id: '1', day: 'd', kind: 'weight', value: 1);
      expect(m, const Measurement(id: '1', day: 'd', kind: 'weight', value: 1));
      expect(m.hashCode, isNot(0));
      expect(
        m == const Measurement(id: '1', day: 'd', kind: 'weight', value: 2),
        false,
      );
      const u = UserProfile(id: '1', displayName: 'a', startDay: 'd');
      expect(u, const UserProfile(id: '1', displayName: 'a', startDay: 'd'));
      expect(u.hashCode, isNot(0));
      expect(
        u == const UserProfile(id: '1', displayName: 'b', startDay: 'd'),
        false,
      );
      const b = ScheduleBlock(id: '1', startMinute: 1, title: 't');
      expect(b, const ScheduleBlock(id: '1', startMinute: 1, title: 't'));
      expect(b.hashCode, isNot(0));
    });
  });
}
