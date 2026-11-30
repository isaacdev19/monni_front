import 'package:core/core.dart';
import 'package:drift/drift.dart';
import 'package:infrastructure/src/database/columns.dart';
import 'package:infrastructure/src/database/tables/categories.dart';

/// Fixed expenses and incomes that repeat every month.
@DataClassName('RecurringItemRow')
class RecurringItems extends Table with RowMetadata {
  /// Name shown to the user.
  late final Column<String> name = text().check(
    name.length.isBiggerThanValue(0),
  )();

  /// Expense or income, stored as text.
  late final Column<String> kind = textEnum<EntryKind>().check(
    kind.isIn(EntryKind.values.map((k) => k.name)),
  )();

  /// Usual amount in whole pesos. Always greater than zero.
  late final Column<int> amount = integer().check(
    amount.isBiggerThanValue(0) & amount.isSmallerOrEqualValue(Money.maxPesos),
  )();

  /// Category of the item.
  TextColumn get categoryId => text().references(Categories, #id)();

  /// Day of the month it is due, 1 to 31. Days past the end of a shorter
  /// month mean its last day; that rule lives in the domain.
  late final Column<int> dayOfMonth = integer().check(
    dayOfMonth.isBetweenValues(1, 31),
  )();

  /// First month it applies to, `YYYY-MM`.
  TextColumn get startMonth => text().check(isIsoMonth('start_month'))();

  /// Last month it applies to, `YYYY-MM`. Null when it has no end.
  TextColumn get endMonth => text().nullable().check(isIsoMonth('end_month'))();

  /// Whether it still repeats.
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  @override
  List<String> get customConstraints => [
    'CHECK (end_month IS NULL OR end_month >= start_month)',
  ];
}
