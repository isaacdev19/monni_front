import 'package:core/core.dart';
import 'package:drift/drift.dart';
import 'package:infrastructure/src/database/columns.dart';
import 'package:infrastructure/src/database/tables/categories.dart';

/// Monthly spending limit per category.
///
/// Only one live budget per month and category. The unique index ignores
/// soft-deleted rows, so deleting a budget frees its month and category.
@DataClassName('BudgetRow')
@TableIndex.sql('''
  CREATE UNIQUE INDEX budgets_month_category ON budgets (month, category_id)
    WHERE deleted_at IS NULL;
''')
class Budgets extends Table with RowMetadata {
  /// Month it applies to, `YYYY-MM`.
  TextColumn get month => text().check(isIsoMonth('month'))();

  /// Category it limits.
  TextColumn get categoryId => text().references(Categories, #id)();

  /// Limit in whole pesos. Always greater than zero.
  late final Column<int> limitAmount = integer().check(
    limitAmount.isBiggerThanValue(0) &
        limitAmount.isSmallerOrEqualValue(Money.maxPesos),
  )();
}
