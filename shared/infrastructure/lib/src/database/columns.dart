import 'package:drift/drift.dart';
import 'package:infrastructure/src/database/utc_millis_converter.dart';
import 'package:uuid/uuid.dart';

/// Columns every table has: a UUID id and the sync timestamps.
///
/// `updatedAt` and `deletedAt` are kept up to date by the repositories.
/// Rows are never deleted: setting `deletedAt` is a soft delete.
mixin RowMetadata on Table {
  /// UUID v7 (time ordered), created on the client.
  TextColumn get id => text().clientDefault(newRowId)();

  /// When the row was created, in UTC.
  IntColumn get createdAt =>
      integer().map(const UtcMillisConverter()).clientDefault(utcNowMillis)();

  /// When the row last changed, in UTC.
  IntColumn get updatedAt =>
      integer().map(const UtcMillisConverter()).clientDefault(utcNowMillis)();

  /// When the row was soft deleted, in UTC. Null while it is alive.
  IntColumn get deletedAt =>
      integer().nullable().map(const UtcMillisConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

const Uuid _uuid = Uuid();

/// A new row id: a UUID v7, ordered by creation time.
String newRowId() => _uuid.v7();

/// The current time in UTC milliseconds, as stored in the timestamp columns.
int utcNowMillis() => DateTime.now().toUtc().millisecondsSinceEpoch;

/// CHECK that the text column [column] is a real day, `YYYY-MM-DD`.
///
/// SQLite's `date()` returns NULL for malformed text and rolls invalid days
/// over (`2026-02-30` becomes `2026-03-02`), so only a real day equals
/// itself. NULL passes, like any CHECK.
Expression<bool> isIsoDay(String column) =>
    CustomExpression<bool>('date("$column") IS "$column"');

/// CHECK that the text column [column] is a month, `YYYY-MM`. NULL passes.
Expression<bool> isIsoMonth(String column) => CustomExpression<bool>(
  '"$column" IS NULL OR date("$column" || \'-01\') IS "$column" || \'-01\'',
);
