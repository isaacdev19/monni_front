import 'package:core/core.dart';
import 'package:drift/drift.dart';
import 'package:infrastructure/src/database/columns.dart';

/// Categories of expenses and incomes.
///
/// A category with transactions is archived, never deleted.
@DataClassName('CategoryRow')
class Categories extends Table with RowMetadata {
  /// Name shown to the user.
  late final Column<String> name = text().check(
    name.length.isBiggerThanValue(0),
  )();

  /// Whether it groups expenses or incomes, stored as text.
  late final Column<String> kind = textEnum<EntryKind>().check(
    kind.isIn(EntryKind.values.map((k) => k.name)),
  )();

  /// Icon key, resolved by the UI.
  late final Column<String> icon = text().check(
    icon.length.isBiggerThanValue(0),
  )();

  /// Position in lists, ascending.
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// Hidden from pickers but kept for its transactions.
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
}
