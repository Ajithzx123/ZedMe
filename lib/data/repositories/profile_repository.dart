import 'package:drift/drift.dart';
import 'package:project2027/core/clock.dart';
import 'package:project2027/data/db/database.dart';
import 'package:project2027/data/db/tables/base_columns.dart';
import 'package:project2027/domain/models/profile.dart';

class ProfileRepository {
  ProfileRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  /// The single profile; null only before the first-run seed.
  Stream<UserProfile?> watch() =>
      (_db.select(
        _db.profile,
      )..where((p) => p.deletedAt.isNull())).watchSingleOrNull().map(
        (p) => p == null
            ? null
            : UserProfile(
                id: p.id,
                displayName: p.displayName,
                startDay: p.startDay,
              ),
      );

  Future<void> update({String? displayName, String? startDay}) => _db
      .update(_db.profile)
      .write(
        ProfileCompanion(
          displayName: displayName == null
              ? const Value.absent()
              : Value(displayName.trim()),
          startDay: startDay == null ? const Value.absent() : Value(startDay),
          updatedAt: Value(_clock.now().toUtc().millisecondsSinceEpoch),
          syncState: const Value(SyncState.pending),
        ),
      );
}
