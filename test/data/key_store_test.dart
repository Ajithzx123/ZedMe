import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:project2027/core/result.dart';
import 'package:project2027/data/db/encryption.dart';
import 'package:project2027/data/services/key_store.dart';

class FakeSecureStore implements SecureKeyValueStore {
  final values = <String, String>{};
  int writes = 0;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    writes++;
    values[key] = value;
  }
}

void main() {
  group('DatabaseKey', () {
    test('generates 256 bits as 64 hex characters', () {
      final key = DatabaseKey.generate(Random(1));
      expect(key.hex, matches(RegExp(r'^[0-9a-f]{64}$')));
    });

    test('two generated keys differ', () {
      expect(DatabaseKey.generate().hex, isNot(DatabaseKey.generate().hex));
    });

    test('fromHex accepts valid keys and normalises case', () {
      final hex = 'AB' * 32;
      expect(DatabaseKey.fromHex(hex).hex, 'ab' * 32);
    });

    test('fromHex rejects malformed keys', () {
      for (final bad in ['', 'abc', 'zz' * 32, 'ab' * 31, 'ab' * 33]) {
        expect(() => DatabaseKey.fromHex(bad), throwsA(isA<AppFailure>()));
      }
    });

    test('toString never reveals the key', () {
      final key = DatabaseKey.generate();
      expect('$key', isNot(contains(key.hex)));
    });
  });

  group('DatabaseKeyStore', () {
    test('creates a key on first run and saves it', () async {
      final store = FakeSecureStore();
      final key = await DatabaseKeyStore(store).getOrCreate();
      expect(store.values[DatabaseKeyStore.storageKey], key.hex);
      expect(store.writes, 1);
    });

    test('returns the same key afterwards without writing again', () async {
      final store = FakeSecureStore();
      final first = await DatabaseKeyStore(store).getOrCreate();
      final second = await DatabaseKeyStore(store).getOrCreate();
      expect(second.hex, first.hex);
      expect(store.writes, 1);
    });

    test('refuses a corrupted key instead of replacing it', () async {
      final store = FakeSecureStore()
        ..values[DatabaseKeyStore.storageKey] = 'corrupted';
      await expectLater(
        DatabaseKeyStore(store).getOrCreate(),
        throwsA(isA<AppFailure>()),
      );
      expect(store.values[DatabaseKeyStore.storageKey], 'corrupted');
      expect(store.writes, 0);
    });

    test('uses the injected generator', () async {
      final fixed = DatabaseKey.fromHex('11' * 32);
      final key = await DatabaseKeyStore(
        FakeSecureStore(),
        generate: () => fixed,
      ).getOrCreate();
      expect(key.hex, fixed.hex);
    });
  });
}
