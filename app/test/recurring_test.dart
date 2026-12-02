import 'package:app/src/bootstrap.dart';
import 'package:app/src/categories/categories_providers.dart';
import 'package:app/src/database/database_provider.dart';
import 'package:app/src/recurring/recurring_providers.dart';
import 'package:app/src/transactions/transactions_providers.dart';
import 'package:core/core.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_recurring/monni_recurring.dart';

void main() {
  test('the providers pay and undo a fixed expense, and the month list '
      'follows', () async {
    final container = await bootstrap(
      overrides: [
        databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
      ],
    );
    addTearDown(container.dispose);
    final home =
        (await container
                .read(categoryRepositoryProvider)
                .watchCategories(EntryKind.expense)
                .first)
            .first;
    final rent = await container
        .read(recurringRepositoryProvider)
        .create(
          RecurringItemInput(
            name: 'Arriendo',
            amount: const Money(1250000),
            categoryId: home.id,
            dayOfMonth: 5,
            startMonth: YearMonth(2026, 1),
          ),
        );
    final nov = YearMonth(2026, 11);
    final today = LocalDate(2026, 11, 3);
    Future<RecurringMonthList> list() =>
        container.read(watchRecurringMonthProvider)(nov, today).first;

    expect((await list()).pendingCount, 1);

    await container.read(markRecurringPaidProvider)(
      item: rent,
      month: nov,
      today: today,
    );

    final paid = await list();
    expect(paid.paidCount, 1);
    expect(paid.paidTotal, const Money(1250000));
    final movements = await container
        .read(transactionRepositoryProvider)
        .watchMonth(nov)
        .first;
    expect(movements.single.recurringItemId, rent.id);

    await container.read(undoRecurringPaymentProvider)(
      itemId: rent.id,
      month: nov,
    );

    expect((await list()).pendingCount, 1);
    expect((await list()).paidCount, 0);
  });
}
