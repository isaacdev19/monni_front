import 'package:app/src/bootstrap.dart';
import 'package:app/src/budget/budget_providers.dart';
import 'package:app/src/categories/categories_providers.dart';
import 'package:app/src/clock/clock_providers.dart';
import 'package:app/src/database/database_provider.dart';
import 'package:core/core.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_budget/monni_budget.dart';

void main() {
  test(
    'the providers deliver a working budget repository and its copy',
    () async {
      final container = await bootstrap(
        overrides: [
          databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
          todayProvider.overrideWithValue(() => LocalDate(2026, 11, 4)),
        ],
      );
      addTearDown(container.dispose);
      final market =
          (await container
                  .read(categoryRepositoryProvider)
                  .watchCategories(EntryKind.expense)
                  .first)
              .first;
      final budgets = container.read(budgetRepositoryProvider);

      await budgets.setLimit(
        YearMonth(2026, 10),
        market.id,
        const Money(650000),
      );
      final result = await container.read(prepareMonthBudgetProvider)(
        YearMonth(2026, 11),
        container.read(todayProvider)(),
      );

      expect(result, BudgetCopied(from: YearMonth(2026, 10), count: 1));
      final november = await budgets.watchMonth(YearMonth(2026, 11)).first;
      expect(november.single.limit, const Money(650000));
    },
  );

  test('the overview provider watches the month budget', () async {
    final container = await bootstrap(
      overrides: [
        databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
      ],
    );
    addTearDown(container.dispose);
    final market =
        (await container
                .read(categoryRepositoryProvider)
                .watchCategories(EntryKind.expense)
                .first)
            .first;
    await container
        .read(budgetRepositoryProvider)
        .setLimit(YearMonth(2026, 11), market.id, const Money(650000));

    final overview = await container
        .read(watchBudgetOverviewProvider)(
          YearMonth(2026, 11),
          LocalDate(2026, 11, 4),
        )
        .first;

    expect(overview.state, BudgetOverviewState.active);
    expect(overview.summary.limit, const Money(650000));
  });
}
