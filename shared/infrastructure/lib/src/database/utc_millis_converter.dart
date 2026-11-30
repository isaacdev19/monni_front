import 'package:drift/drift.dart';

/// Stores a [DateTime] as milliseconds since the epoch, in UTC.
///
/// Drift's own `dateTime()` keeps whole seconds only; sync by `updatedAt`
/// needs to tell apart two edits made in the same second. Values read back
/// are always UTC.
final class UtcMillisConverter extends TypeConverter<DateTime, int> {
  /// Creates the converter. It holds no state.
  const UtcMillisConverter();

  @override
  DateTime fromSql(int fromDb) =>
      DateTime.fromMillisecondsSinceEpoch(fromDb, isUtc: true);

  @override
  int toSql(DateTime value) => value.toUtc().millisecondsSinceEpoch;
}
