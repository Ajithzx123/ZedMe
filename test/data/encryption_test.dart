import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project2027/core/clock.dart';
import 'package:project2027/core/result.dart';
import 'package:project2027/data/db/database.dart';
import 'package:project2027/data/db/encryption.dart';
import 'package:project2027/data/repositories/settings_repository.dart';
import 'package:sqlite3/common.dart' as sqlite;
import 'package:sqlite3/sqlite3.dart' as native;

/// These tests need SQLCipher linked in (pubspec `hooks`). They prove that
/// data on disk is really encrypted, which is the point of D-003.
void main() {
  late Directory dir;
  late File file;
  final keyA = DatabaseKey.fromHex('aa' * 32);
  final keyB = DatabaseKey.fromHex('bb' * 32);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('ascend_enc_');
    file = File('${dir.path}/test.db');
  });

  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  AppDatabase open(DatabaseKey key) => AppDatabase(
    NativeDatabase(file, setup: (raw) => applyEncryptionKey(raw, key)),
  );

  Future<void> writeSecret(DatabaseKey key) async {
    final db = open(key);
    await SettingsRepository(
      db,
      FixedClock(DateTime.utc(2026, 12, 10)),
    ).write('note', 'PLAINTEXT-MARKER-12345');
    await db.close();
  }

  test('SQLCipher is linked into this build', () {
    final raw = native.sqlite3.openInMemory();
    addTearDown(raw.close);
    final version = raw.select('PRAGMA cipher_version;');
    expect(version, isNotEmpty);
  });

  test('data round-trips with the right key', () async {
    await writeSecret(keyA);
    final db = open(keyA);
    addTearDown(db.close);
    final repo = SettingsRepository(db, const SystemClock());
    expect(await repo.read('note'), 'PLAINTEXT-MARKER-12345');
  });

  test('file on disk contains no plaintext and no SQLite header', () async {
    await writeSecret(keyA);
    final bytes = file.readAsBytesSync();
    final text = String.fromCharCodes(bytes);
    expect(text, isNot(contains('PLAINTEXT-MARKER')));
    expect(text, isNot(contains('SQLite format 3')));
    expect(text, isNot(contains('settings')));
  });

  test('the wrong key cannot open the database', () async {
    await writeSecret(keyA);
    final db = open(keyB);
    addTearDown(db.close);
    await expectLater(
      SettingsRepository(db, const SystemClock()).read('note'),
      throwsA(anything),
    );
  });

  test('opening without any key fails', () async {
    await writeSecret(keyA);
    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    await expectLater(
      SettingsRepository(db, const SystemClock()).read('note'),
      throwsA(anything),
    );
  });

  test('refuses to open when the library is not SQLCipher', () {
    // A fake database whose cipher_version is empty simulates plain SQLite.
    final raw = _PlainSqlite();
    expect(
      () => applyEncryptionKey(raw, keyA),
      throwsA(isA<AppFailure>()),
    );
    expect(raw.disposed, isTrue);
  });
}

class _PlainSqlite implements sqlite.CommonDatabase {
  bool disposed = false;

  @override
  sqlite.ResultSet select(String sql, [List<Object?> parameters = const []]) =>
      native.sqlite3.openInMemory().select('SELECT 1 WHERE 0;');

  @override
  void close() => disposed = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
