import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project2027/core/clock.dart';
import 'package:project2027/core/result.dart';
import 'package:project2027/data/db/database.dart';
import 'package:project2027/data/repositories/settings_repository.dart';
import 'package:project2027/data/services/legacy_importer.dart';
import 'package:project2027/data/services/prefs_legacy_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MapSource implements LegacyPrefsSource {
  MapSource(this.data);
  final Map<String, String> data;
  @override
  Future<String?> readString(String key) async => data[key];
}

void main() {
  final clock = FixedClock(DateTime(2026, 12, 20, 9));
  final days = File('test/fixtures/legacy_days.json').readAsStringSync();
  final body = File('test/fixtures/legacy_body.json').readAsStringSync();
  late AppDatabase db;
  late SettingsRepository settings;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory(), clock: clock);
    settings = SettingsRepository(db, clock);
  });
  tearDown(() => db.close());

  LegacyImporter importer(Map<String, String> data) =>
      LegacyImporter(db, clock, MapSource(data), settings);

  test('imports recorded legacy JSON onto the 7 seeded habits', () async {
    final r = await importer({'days': days, 'body': body}).run();
    final summary = (r as Ok<LegacyImportSummary?>).value!;

    // Day 1 done [T,T,F,T,T,T,F,T,T] drops positions 3 and 4 -> T,T,F,T,F,T,T
    // Day 3 done [T,...,T] -> habit 1 and 7.
    expect(summary.habitTicks, 5 + 2);
    expect(summary.checkIns, 2);
    expect(summary.measurements, 3);
    expect(summary.skippedDays, 2 + 3);

    final habits = await (db.select(
      db.habits,
    )..orderBy([(h) => OrderingTerm.asc(h.sortOrder)])).get();
    final logs = await db.select(db.habitLogs).get();
    Set<int> doneOn(String day) => {
      for (final l in logs.where((l) => l.day == day))
        habits.indexWhere((h) => h.id == l.habitId),
    };
    expect(doneOn('2026-12-10'), {0, 1, 3, 5, 6});
    expect(doneOn('2026-12-11'), isEmpty);
    expect(doneOn('2026-12-12'), {0, 6});

    final c = await (db.select(
      db.checkIns,
    )..where((c) => c.day.equals('2026-12-10'))).getSingle();
    expect(c.wakeMinute, 345);
    expect(c.challenge, 'Staying focused');
    expect(c.improvement, 'Leave earlier');
    expect(c.wentWell, 'Gym: Upper body\nFood: On target\nMood / energy: good');
    final free = await (db.select(
      db.checkIns,
    )..where((c) => c.day.equals('2026-12-12'))).getSingle();
    expect(free.wakeMinute, isNull);
    expect(free.wentWell, 'Wake-up time: ok I think');

    final m = await db.select(db.measurements).get();
    expect(
      {for (final x in m) '${x.kind}:${x.day}': x.value},
      {
        'weight:2026-12-10': 7250,
        'waist:2026-12-10': 8100,
        'weight:2026-12-17': 7210,
      },
    );
  });

  test('runs once: a second call changes nothing', () async {
    final i = importer({'days': days, 'body': body});
    await i.run();
    final before = (await db.select(db.habitLogs).get()).length;
    expect(((await i.run()) as Ok<LegacyImportSummary?>).value, isNull);
    expect((await db.select(db.habitLogs).get()).length, before);
    expect(await settings.read(LegacyImporter.doneFlag), 'done');
  });

  test('nothing to import still sets the flag', () async {
    expect(
      ((await importer({}).run()) as Ok<LegacyImportSummary?>).value,
      null,
    );
    expect(await settings.read(LegacyImporter.doneFlag), 'empty');
  });

  test('bad JSON fails cleanly, writes nothing and can retry', () async {
    final r = await importer({'days': '{oops'}).run();
    expect(r, isA<Err<LegacyImportSummary?>>());
    expect(await db.select(db.habitLogs).get(), isEmpty);
    expect(await settings.read(LegacyImporter.doneFlag), isNull);
  });

  test('only days or only body, and wrong shapes, are tolerated', () async {
    final r = await importer({'body': '{"a":1}', 'days': '[1]'}).run();
    expect((r as Ok<LegacyImportSummary?>).value, const LegacyImportSummary());
  });

  test('more legacy marks than habits are ignored', () async {
    final r = await importer({
      'days': '{"2026-12-10":{"done":[${List.filled(12, 'true').join(',')}]}}',
    }).run();
    expect((r as Ok<LegacyImportSummary?>).value!.habitTicks, 7);
  });

  test('wake-up time parsing', () {
    int? p(String s) => LegacyImporter.parseWakeMinute(s);
    expect(p('5:45'), 345);
    expect(p('05.45'), 345);
    expect(p('5:45 AM'), 345);
    expect(p('6:10 pm'), 18 * 60 + 10);
    expect(p('12:05 AM'), 5);
    expect(p('12:05 PM'), 12 * 60 + 5);
    expect(p('25:00'), isNull);
    expect(p('5:99'), isNull);
    expect(p('around six'), isNull);
  });

  test('summary equality', () {
    expect(
      const LegacyImportSummary(habitTicks: 1),
      const LegacyImportSummary(habitTicks: 1),
    );
    expect(
      const LegacyImportSummary().hashCode,
      const LegacyImportSummary().hashCode,
    );
    expect(
      const LegacyImportSummary() == const LegacyImportSummary(checkIns: 1),
      false,
    );
  });

  test('prefs adapter reads strings', () async {
    SharedPreferences.setMockInitialValues({'days': '{}'});
    final prefs = await SharedPreferences.getInstance();
    final s = PrefsLegacySource(prefs);
    expect(await s.readString('days'), '{}');
    expect(await s.readString('body'), isNull);
  });
}
