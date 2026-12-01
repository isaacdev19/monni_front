import 'package:core/core.dart';

/// Which transactions a list shows: all, only expenses or only incomes
/// (the "Todos", "Gastos" and "Ingresos" chips).
enum TransactionFilter {
  /// Expenses and incomes.
  all,

  /// Only expenses.
  expenses,

  /// Only incomes.
  incomes;

  /// The kind it keeps, or null when it keeps both.
  EntryKind? get kind => switch (this) {
    all => null,
    expenses => EntryKind.expense,
    incomes => EntryKind.income,
  };

  /// Whether a transaction of [kind] passes this filter.
  bool accepts(EntryKind kind) => this.kind == null || this.kind == kind;
}
