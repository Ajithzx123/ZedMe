import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:project2027/data/db/encryption.dart';

/// Minimal secure key-value storage, so tests can fake it.
abstract interface class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

/// Android Keystore-backed storage.
class PlatformSecureStore implements SecureKeyValueStore {
  const PlatformSecureStore([
    this._storage = const FlutterSecureStorage(),
  ]);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
}

/// Creates the database key on first run and returns the same key afterwards.
class DatabaseKeyStore {
  DatabaseKeyStore(this._store, {DatabaseKey Function()? generate})
    : _generate = generate ?? DatabaseKey.generate;

  static const storageKey = 'ascend.db_key.v1';

  final SecureKeyValueStore _store;
  final DatabaseKey Function() _generate;

  /// Returns the stored key, creating and saving one if none exists.
  ///
  /// A malformed stored key throws instead of being replaced: silently
  /// generating a new key would orphan the existing encrypted data.
  Future<DatabaseKey> getOrCreate() async {
    final existing = await _store.read(storageKey);
    if (existing != null) return DatabaseKey.fromHex(existing);
    final key = _generate();
    await _store.write(storageKey, key.hex);
    return key;
  }
}
