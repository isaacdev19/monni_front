import 'package:app/src/categories/categories_providers.dart';
import 'package:app/src/clock/clock_providers.dart';
import 'package:app/src/database/database_provider.dart';
import 'package:app/src/transactions/transactions_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monni_budget/monni_budget.dart';

/// The budget repository. Typed as [BudgetRepository] so readers depend on
/// the interface only. It checks categories through the categories
/// feature's public repository.
final Provider<BudgetRepository> budgetRepositoryProvider =
    Provider<BudgetRepository>(
      (ref) => DriftBudgetRepository(
        ref.watch(databaseProvider),
        categories: ref.watch(categoryRepositoryProvider),
        now: ref.watch(nowProvider),
      ),
    );

/// «Month without budget → copy the previous one», for the budget screen.
final Provider<PrepareMonthBudget> prepareMonthBudgetProvider =
    Provider<PrepareMonthBudget>(
      (ref) => PrepareMonthBudget(ref.watch(budgetRepositoryProvider)),
    );

/// The month's budget overview for the budget screen: limits, spending by
/// category from transactions, and the category order.
final Provider<WatchBudgetOverview> watchBudgetOverviewProvider =
    Provider<WatchBudgetOverview>(
      (ref) => watchBudgetOverviewFrom(
        budgets: ref.watch(budgetRepositoryProvider),
        transactions: ref.watch(transactionRepositoryProvider),
        categories: ref.watch(categoryRepositoryProvider),
      ),
    );
