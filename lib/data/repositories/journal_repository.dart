import 'package:drift/drift.dart';
import 'package:project2027/core/clock.dart';
import 'package:project2027/data/db/database.dart';
import 'package:project2027/data/db/tables/base_columns.dart';
import 'package:project2027/domain/models/journal_entry.dart';

class JournalRepository {
  JournalRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  int get _nowMs => _clock.now().toUtc().millisecondsSinceEpoch;

  /// Entries from [from] to [to] (inclusive days), newest first.
  Stream<List<JournalEntry>> watchRange(String from, String to) =>
      (_db.select(_db.journalEntries)
            ..where(
              (e) =>
                  e.day.isBiggerOrEqualValue(from) &
                  e.day.isSmallerOrEqualValue(to) &
                  e.deletedAt.isNull(),
            )
            ..orderBy([
              (e) => OrderingTerm.desc(e.day),
              (e) => OrderingTerm.desc(e.createdAt),
            ]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                JournalEntry(
                  id: r.id,
                  day: r.day,
                  kind: JournalKind.parse(r.kind),
                  body: r.body,
                ),
            ],
          );

  /// Returns null for a blank body.
  Future<String?> add(
    String day,
    String body, {
    JournalKind kind = JournalKind.free,
  }) async {
    final text = body.trim();
    if (text.isEmpty) return null;
    final now = _nowMs;
    final row = await _db
        .into(_db.journalEntries)
        .insertReturning(
          JournalEntriesCompanion.insert(
            day: day,
            kind: Value(kind.name),
            body: text,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return row.id;
  }

  Future<void> edit(String id, String body) => _touch(
    id,
    JournalEntriesCompanion(body: Value(body.trim())),
  );

  Future<void> delete(String id) =>
      _touch(id, JournalEntriesCompanion(deletedAt: Value(_nowMs)));

  Future<void> _touch(String id, JournalEntriesCompanion change) =>
      (_db.update(_db.journalEntries)..where((e) => e.id.equals(id))).write(
        change.copyWith(
          updatedAt: Value(_nowMs),
          syncState: const Value(SyncState.pending),
        ),
      );
}
