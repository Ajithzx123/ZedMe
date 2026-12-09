import 'dart:math';

import 'package:project2027/core/result.dart';
import 'package:sqlite3/common.dart';

/// A 256-bit database key. Never printed: [toString] hides the value.
class DatabaseKey {
  DatabaseKey._(this.hex);

  /// Wraps an existing 64-character hex key, e.g. read from secure storage.
  factory DatabaseKey.fromHex(String hex) {
    if (!_hexKey.hasMatch(hex)) {
      throw const AppFailure('Stored database key is malformed');
    }
    return DatabaseKey._(hex.toLowerCase());
  }

  /// Generates a fresh random key. [random] must be cryptographically secure
  /// in production; tests pass a seeded one.
  factory DatabaseKey.generate([Random? random]) {
    final r = random ?? Random.secure();
    final bytes = List<int>.generate(32, (_) => r.nextInt(256));
    return DatabaseKey._(
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(),
    );
  }

  static final _hexKey = RegExp(r'^[0-9a-fA-F]{64}$');

  final String hex;

  @override
  String toString() => 'DatabaseKey(<hidden>)';
}

/// Unlocks an SQLCipher database. Call this first in the open `setup`
/// callback, before any other statement.
///
/// Throws [AppFailure] if the linked SQLite is not SQLCipher, so the app can
/// never silently write an unencrypted database.
void applyEncryptionKey(CommonDatabase raw, DatabaseKey key) {
  final version = raw.select('PRAGMA cipher_version;');
  if (version.isEmpty || '${version.first.values.first}'.isEmpty) {
    raw.close();
    throw const AppFailure('SQLCipher is not available: refusing to open');
  }
  raw
    // Raw-key syntax: skips the slow passphrase derivation since the key is
    // already 256 random bits.
    ..execute("PRAGMA key = \"x'${key.hex}'\";")
    // Forces a read so a wrong key fails here, not on the first query.
    ..select('SELECT count(*) FROM sqlite_master;');
}
