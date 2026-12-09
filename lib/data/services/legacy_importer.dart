import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:meta/meta.dart';
import 'package:project2027/core/clock.dart';
import 'package:project2027/core/day.dart';
import 'package:project2027/core/result.dart';
import 'package:project2027/data/db/database.dart';
import 'package:project2027/data/repositories/settings_repository.dart';

/// Where the old tracker's data lives. The real implementation reads
/// `shared_preferences`; tests pass a map.
// ignore: one_member_abstracts, an injectable seam that tests replace.
abstract interface class LegacyPrefsSource {
  /// The raw string stored under [key], or null.
  Future<String?> readString(String key);
}

@immutable
class LegacyImportSummary {
  const LegacyImportSummary({
    this.habitTicks = 0,
    this.checkIns = 0,
    this.measurements = 0,
    this.skippedDays = 0,
  });

  final int habitTicks;
  final int checkIns;
  final int measurements;

  /// Days or entries that could not be read and were left out.
  final int skippedDays;

  @override
  bool operator ==(Object other) =>
      other is LegacyImportSummary &&
      other.habitTicks == habitTicks &&
      other.checkIns == checkIns &&
      other.measurements == measurements &&
      other.skippedDays == skippedDays;

  @override
  int get hashCode =>
      Object.hash(habitTicks, checkIns, measurements, skippedDays);
}

/// One-time import of the first Project 2027 tracker (PLAN §5.5).
///
/// Legacy layout, from the old app's `Store`:
/// - `days`: `{ "yyyy-MM-dd": { "done": [bool x 9], "notes": {field: text} } }`
/// - `body`: `[ { "date": "yyyy-MM-dd", "weight": kg, "waist": cm | null } ]`
///
/// The 9 legacy checkmarks map onto the 7 seeded habits by dropping legacy
/// positions 3 and 4 and keeping the rest in order. Notes map to the check-in:
/// wake-up time (when it reads as a time), biggest challenge and tomorrow's
/// improvement land in their own fields; the remaining notes are kept under
/// "went well" so nothing is lost.
/// The whole import is one transaction and runs at most once.
class LegacyImporter {
  LegacyImporter(this._db, this._clock, this._source, this._settings);

  /// Setting that marks the import as finished.
  static const doneFlag = 'legacy_import_done';

  /// Legacy checkmark positions that no longer exist (0-based).
  static const droppedPositions = {3, 4};

  static const _keptNotes = ['Gym', 'Food', 'Learning', 'Mood / energy'];

  final AppDatabase _db;
  final Clock _clock;
  final LegacyPrefsSource _source;
  final SettingsRepository _settings;

  /// Returns null when the import already ran or there is nothing to import.
  Future<Result<LegacyImportSummary?>> run() => Result.guard(() async {
    if (await _settings.read(doneFlag) != null) return null;
    final daysRaw = await _source.readString('days');
    final bodyRaw = await _source.readString('body');
    if (daysRaw == null && bodyRaw == null) {
      await _settings.write(doneFlag, 'empty');
      return null;
    }

    final Object? days;
    final Object? body;
    try {
      days = daysRaw == null ? null : jsonDecode(daysRaw);
      body = bodyRaw == null ? null : jsonDecode(bodyRaw);
    } on FormatException catch (e) {
      throw AppFailure('Old tracker data is not valid JSON', cause: e);
    }

    final habits =
        await (_db.select(_db.habits)
              ..where((h) => h.deletedAt.isNull())
              ..orderBy([(h) => OrderingTerm.asc(h.sortOrder)]))
            .get();
    final now = _clock.now().toUtc().millisecondsSinceEpoch;
    var ticks = 0;
    var checkIns = 0;
    var measurements = 0;
    var skipped = 0;

    await _db.transaction(() async {
      if (days is Map<String, dynamic>) {
        for (final entry in days.entries) {
          final day = _validDay(entry.key);
          final value = entry.value;
          if (day == null || value is! Map<String, dynamic>) {
            skipped++;
            continue;
          }
          ticks += await _importTicks(day, value['done'], habits, now);
          if (await _importCheckIn(day, value['notes'], now)) checkIns++;
        }
      }
      if (body is List<dynamic>) {
        for (final item in body) {
          final added = await _importMeasurements(item, now);
          if (added == 0) {
            skipped++;
          } else {
            measurements += added;
          }
        }
      }
      await _settings.write(doneFlag, 'done');
    });

    return LegacyImportSummary(
      habitTicks: ticks,
      checkIns: checkIns,
      measurements: measurements,
      skippedDays: skipped,
    );
  });

  String? _validDay(String key) {
    try {
      return dayKey(parseDayKey(key));
    } on FormatException {
      return null;
    }
  }

  Future<int> _importTicks(
    String day,
    Object? done,
    List<HabitRow> habits,
    int now,
  ) async {
    if (done is! List<dynamic>) return 0;
    var n = 0;
    var target = 0;
    for (var i = 0; i < done.length; i++) {
      if (droppedPositions.contains(i)) continue;
      final index = target++;
      if (done[i] != true || index >= habits.length) continue;
      await _db
          .into(_db.habitLogs)
          .insert(
            HabitLogsCompanion.insert(
              habitId: habits[index].id,
              day: day,
              createdAt: now,
              updatedAt: now,
            ),
            mode: InsertMode.insertOrIgnore,
          );
      n++;
    }
    return n;
  }

  Future<bool> _importCheckIn(String day, Object? notes, int now) async {
    if (notes is! Map<String, dynamic>) return false;
    String note(String k) => (notes[k]?.toString() ?? '').trim();
    final wake = note('Wake-up time');
    final challenge = note('Biggest challenge');
    final improvement = note("Tomorrow's improvement");
    final wakeMinute = parseWakeMinute(wake);
    final kept = [
      // Free-text wake-up notes have no time to store; keep the words.
      if (wake.isNotEmpty && wakeMinute == null) 'Wake-up time: $wake',
      for (final k in _keptNotes)
        if (note(k).isNotEmpty) '$k: ${note(k)}',
    ].join('\n');
    if ([wake, challenge, improvement, kept].every((s) => s.isEmpty)) {
      return false;
    }
    await _db
        .into(_db.checkIns)
        .insert(
          CheckInsCompanion.insert(
            day: day,
            wakeMinute: Value(wakeMinute),
            wentWell: Value(kept),
            challenge: Value(challenge),
            improvement: Value(improvement),
            createdAt: now,
            updatedAt: now,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    return true;
  }

  Future<int> _importMeasurements(Object? item, int now) async {
    if (item is! Map<String, dynamic>) return 0;
    final day = _validDay(item['date']?.toString() ?? '');
    final weight = item['weight'];
    if (day == null || weight is! num) return 0;
    var n = 0;
    Future<void> add(String kind, num value) async {
      await _db
          .into(_db.measurements)
          .insert(
            MeasurementsCompanion.insert(
              day: day,
              kind: kind,
              value: (value * 100).round(),
              createdAt: now,
              updatedAt: now,
            ),
          );
      n++;
    }

    await add('weight', weight);
    final waist = item['waist'];
    if (waist is num) await add('waist', waist);
    return n;
  }

  /// Parses "5:45", "05:45", "5.45" or "5:45 AM/PM" into minutes from
  /// midnight; null when it is free text.
  @visibleForTesting
  static int? parseWakeMinute(String text) {
    final m = RegExp(
      r'^(\d{1,2})[:.](\d{2})\s*(am|pm)?$',
      caseSensitive: false,
    ).firstMatch(text.trim());
    if (m == null) return null;
    var h = int.parse(m.group(1)!);
    final min = int.parse(m.group(2)!);
    final ap = m.group(3)?.toLowerCase();
    if (ap == 'pm' && h < 12) h += 12;
    if (ap == 'am' && h == 12) h = 0;
    if (h > 23 || min > 59) return null;
    return h * 60 + min;
  }
}
