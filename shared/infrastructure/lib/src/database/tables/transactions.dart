import 'package:core/core.dart';
import 'package:drift/drift.dart';
import 'package:infrastructure/src/database/columns.dart';
import 'package:infrastructure/src/database/tables/categories.dart';
import 'package:infrastructure/src/database/tables/recurring_items.dart';

/// Expenses and incomes the user registers.
@DataClassName('TransactionRow')
@TableIndex(name: 'transactions_date', columns: {#date})
@TableIndex(name: 'transactions_category_date', columns: {#categoryId, #date})
@TableIndex(name: 'transactions_recurring_item', columns: {#recurringItemId})
// One live payment per recurring item and month (the month of `date`).
// Deleted payments are left out, so undoing frees the month again.
@TableIndex.sql('''
  CREATE UNIQUE INDEX transactions_recurring_month
    ON transactions (recurring_item_id, substr(date, 1, 7))
    WHERE deleted_at IS NULL AND recurring_item_id IS NOT NULL;
''')
class Transactions extends Table with RowMetadata {
  /// Expense or income, stored as text.
  late final Column<String> kind = textEnum<EntryKind>().check(
    kind.isIn(EntryKind.values.map((k) => k.name)),
  )();

  /// Amount in whole pesos. Always greater than zero; [kind] gives the sign.
  late final Column<int> amount = integer().check(
    amount.isBiggerThanValue(0) & amount.isSmallerOrEqualValue(Money.maxPesos),
  )();

  /// Category of the transaction.
  TextColumn get categoryId => text().references(Categories, #id)();

  /// Calendar day, `YYYY-MM-DD`, in the user's local time. Never converted
  /// to UTC, so a purchase at 9 p.m. in Bogotá stays on its day.
  TextColumn get date => text().check(isIsoDay('date'))();

  /// Optional note. Empty notes are stored as null.
  TextColumn get note => text().nullable()();

  /// Whether it is a fixed expense or income.
  BoolColumn get isFixed => boolean().withDefault(const Constant(false))();

  /// Recurring item this transaction pays, if any.
  TextColumn get recurringItemId =>
      text().nullable().references(RecurringItems, #id)();
}
