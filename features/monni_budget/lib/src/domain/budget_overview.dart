import 'package:core/core.dart';
import 'package:monni_budget/src/domain/budget_copy_result.dart';
import 'package:monni_budget/src/domain/budget_limit.dart';
import 'package:monni_budget/src/domain/budget_summary.dart';
import 'package:monni_budget/src/domain/budget_usage.dart';

/// What the budget screen shows for a month.
enum BudgetOverviewState {
  /// The month has no limit: «Crear presupuesto» (Figma 47:870).
  noBudget,

  /// The limits were just copied from an earlier month: «Copiamos tu
  /// presupuesto de noviembre» (Figma 47:972).
  copied,

  /// The month has limits.
  active,
}

/// Spending in a category without a limit this month. It is listed apart
/// («sin tope») and never counts in the summary.
final class UnlimitedSpending {
  /// Creates the entry.
  const UnlimitedSpending({required this.categoryId, required this.spent});

  /// The category.
  final String categoryId;

  /// Spent this month.
  final Money spent;

  @override
  bool operator ==(Object other) =>
      other is UnlimitedSpending &&
      other.categoryId == categoryId &&
      other.spent == spent;

  @override
  int get hashCode => Object.hash(categoryId, spent);

  @override
  String toString() => 'UnlimitedSpending($categoryId, ${spent.pesos})';
}

/// A month's budget, ready for the screen: the summary card, the
/// categories with a limit, the spending without one, and the alerts.
///
/// Only categories with a limit count: total = sum of the limits, spent =
/// what those categories spent, available = total − spent (can be
/// negative), and the donut percentage is not clamped.
final class BudgetOverview {
  const BudgetOverview._({
    required this.month,
    required this.state,
    required this.copiedFrom,
    required this.summary,
    required this.categories,
    required this.unlimited,
  });

  /// Builds the overview of [month].
  ///
  /// [spentByCategory] is what each expense category spent this month.
  /// [categoryOrder] lists the expense categories, archived ones included,
  /// in their own order; categories missing from it go last, by id. [copy]
  /// is what preparing the month did when the screen opened it.
  factory BudgetOverview.from({
    required YearMonth month,
    required List<BudgetLimit> limits,
    required Map<String, Money> spentByCategory,
    required List<String> categoryOrder,
    BudgetCopyResult? copy,
  }) {
    final position = {
      for (final (index, id) in categoryOrder.indexed) id: index,
    };
    int byOrder(String a, String b) {
      final pa = position[a];
      final pb = position[b];
      if (pa != null && pb != null) return pa.compareTo(pb);
      if (pa != null) return -1;
      if (pb != null) return 1;
      return a.compareTo(b);
    }

    final usages = <BudgetUsage>[];
    for (final limit in limits) {
      final usage = BudgetUsage.of(
        categoryId: limit.categoryId,
        spent: spentByCategory[limit.categoryId] ?? Money.zero,
        limit: limit.limit,
      );
      if (usage != null) usages.add(usage);
    }
    usages.sort((a, b) => byOrder(a.categoryId, b.categoryId));

    final limited = {for (final usage in usages) usage.categoryId};
    final unlimited = [
      for (final MapEntry(key: id, value: spent) in spentByCategory.entries)
        if (!limited.contains(id) && spent.isPositive)
          UnlimitedSpending(categoryId: id, spent: spent),
    ]..sort((a, b) => byOrder(a.categoryId, b.categoryId));

    final from = copy is BudgetCopied ? copy.from : null;
    final state = usages.isEmpty
        ? BudgetOverviewState.noBudget
        : from != null
        ? BudgetOverviewState.copied
        : BudgetOverviewState.active;
    return BudgetOverview._(
      month: month,
      state: state,
      copiedFrom: state == BudgetOverviewState.copied ? from : null,
      summary: usages.isEmpty ? BudgetSummary.empty : BudgetSummary.of(usages),
      categories: List.unmodifiable(usages),
      unlimited: List.unmodifiable(unlimited),
    );
  }

  /// The month shown.
  final YearMonth month;

  /// No budget, just copied, or active.
  final BudgetOverviewState state;

  /// The month the limits were copied from, only when [state] is
  /// [BudgetOverviewState.copied].
  final YearMonth? copiedFrom;

  /// Totals, donut percentage, status and alerts of the categories with a
  /// limit.
  final BudgetSummary summary;

  /// Categories with a limit, in category order.
  final List<BudgetUsage> categories;

  /// Spending without a limit, in category order. Not in [summary].
  final List<UnlimitedSpending> unlimited;

  /// Categories near or over their limit, most urgent first.
  List<BudgetUsage> get alerts => summary.alerts;

  @override
  bool operator ==(Object other) =>
      other is BudgetOverview &&
      other.month == month &&
      other.state == state &&
      other.copiedFrom == copiedFrom &&
      other.summary == summary &&
      _sameList(other.categories, categories) &&
      _sameList(other.unlimited, unlimited);

  static bool _sameList(List<Object> a, List<Object> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    month,
    state,
    copiedFrom,
    summary,
    Object.hashAll(categories),
    Object.hashAll(unlimited),
  );

  @override
  String toString() =>
      'BudgetOverview($month, ${state.name}, ${categories.length} limits, '
      '${unlimited.length} without)';
}
