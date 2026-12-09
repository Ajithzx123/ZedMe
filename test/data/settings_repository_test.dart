import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project2027/core/clock.dart';
import 'package:project2027/data/db/database.dart';
import 'package:project2027/data/db/tables/base_columns.dart';
import 'package:project2027/data/repositories/settings_repository.dart';

void main() {
  late AppDatabase db;
  late FixedClock clock;
  late SettingsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = FixedClock(DateTime.utc(2026, 12, 10, 6));
    repo = SettingsRepository(db, clock);
  });

  tearDown(() => db.close());

  Future<Setting> row(String key) =>
      (db.select(db.settings)..where((s) => s.key.equals(key))).getSingle();

  test('read returns null for unknown keys', () async {
    expect(await repo.read('theme'), isNull);
  });

  test('write then read', () async {
    await repo.write('theme', 'dark');
    expect(await repo.read('theme'), 'dark');
  });

  group('row conventions', () {
    test('id is a UUID v7', () async {
      await repo.write('theme', 'dark');
      final id = (await row('theme')).id;
      expect(
        id,
        matches(
          RegExp(
            '^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-'
            r'[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
    });

    test('timestamps come from the injected clock, in UTC ms', () async {
      await repo.write('theme', 'dark');
      final r = await row('theme');
      final expected = DateTime.utc(2026, 12, 10, 6).millisecondsSinceEpoch;
      expect(r.createdAt, expected);
      expect(r.updatedAt, expected);
      expect(r.deletedAt, isNull);
    });

    test('new rows are pending sync', () async {
      await repo.write('theme', 'dark');
      expect((await row('theme')).syncState, SyncState.pending);
    });

    test('ids are unique across rows', () async {
      await repo.write('a', '1');
      await repo.write('b', '2');
      expect((await row('a')).id, isNot((await row('b')).id));
    });
  });

  group('update', () {
    test('keeps id and createdAt, bumps updatedAt, marks pending', () async {
      await repo.write('theme', 'dark');
      final first = await row('theme');
      // Pretend the row was synced.
      await (db.update(db.settings)..where((s) => s.key.equals('theme'))).write(
        const SettingsCompanion(syncState: Value(SyncState.synced)),
      );

      clock.advance(const Duration(minutes: 5));
      await repo.write('theme', 'light');
      final second = await row('theme');

      expect(second.id, first.id);
      expect(second.createdAt, first.createdAt);
      expect(second.updatedAt, greaterThan(first.updatedAt));
      expect(second.value, 'light');
      expect(second.syncState, SyncState.pending);
      expect(await db.select(db.settings).get(), hasLength(1));
    });
  });

  group('soft delete', () {
    test('hides the value but keeps the row for sync', () async {
      await repo.write('theme', 'dark');
      clock.advance(const Duration(minutes: 1));
      await repo.delete('theme');

      expect(await repo.read('theme'), isNull);
      final r = await row('theme');
      expect(r.deletedAt, isNotNull);
      expect(r.syncState, SyncState.pending);
    });

    test('writing again restores the same row', () async {
      await repo.write('theme', 'dark');
      final id = (await row('theme')).id;
      await repo.delete('theme');
      await repo.write('theme', 'light');

      expect(await repo.read('theme'), 'light');
      final r = await row('theme');
      expect(r.id, id);
      expect(r.deletedAt, isNull);
    });
  });

  test('watch emits changes as they happen', () async {
    final seen = <String?>[];
    final sub = repo.watch('theme').listen(seen.add);
    await pumpEventQueue();
    await repo.write('theme', 'dark');
    await pumpEventQueue();
    await repo.write('theme', 'light');
    await pumpEventQueue();
    await repo.delete('theme');
    await pumpEventQueue();
    await sub.cancel();
    expect(seen, [null, 'dark', 'light', null]);
  });
}
