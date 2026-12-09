import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

/// Public because generated Drift code references it.
const ascendUuid = Uuid();

/// Sync state of a row (PLAN §5.2).
abstract final class SyncState {
  static const synced = 0;
  static const pending = 1;
}

/// Columns every ASCEND table has.
///
/// - `id`: UUID v7 generated on the device, so rows created offline never
///   collide when synced, and time-ordered for index locality.
/// - `createdAt` / `updatedAt`: UTC milliseconds. Required with no default so
///   repositories must pass them from the injected `Clock`.
/// - `deletedAt`: soft delete, so deletions can sync.
/// - `syncState`: new and changed rows start `pending`.
mixin BaseColumns on Table {
  TextColumn get id => text().clientDefault(() => ascendUuid.v7())();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();
  IntColumn get syncState =>
      integer().withDefault(const Constant(SyncState.pending))();

  @override
  Set<Column> get primaryKey => {id};
}
