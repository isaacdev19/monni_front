import 'package:app/src/bootstrap.dart';
import 'package:app/src/categories/categories_providers.dart';
import 'package:app/src/database/database_provider.dart';
import 'package:app/src/transactions/transactions_providers.dart';
import 'package:core/core.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_transactions/monni_transactions.dart';

void main() {
  test('the provider delivers a working TransactionRepository', () async {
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

    final repository = container.read(transactionRepositoryProvider);
    final created = await repository.create(
      TransactionInput(
        kind: EntryKind.expense,
        amount: const Money(185400),
        categoryId: market.id,
        date: LocalDate(2026, 11, 30),
      ),
    );

    expect(repository, isA<TransactionRepository>());
    expect(await repository.findById(created.id), created);
    expect(
      (await repository.watchMonthSummary(YearMonth(2026, 11)).first).expenses,
      const Money(185400),
    );
  });
}
