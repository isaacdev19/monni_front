import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/test_database.dart';

void main() {
  late MonniDatabase db;
  late DriftTransactionRepository repository;
  late WatchMonthOverview watch;
  late Category market;
  late Category salary;

  setUp(() async {
    db = openTestDatabase();
    final clock = steppingClock();
    final categories = DriftCategoryRepository(db, now: clock);
    repository = DriftTransactionRepository(
      db,
      categories: categories,
      now: clock,
    );
    watch = WatchMonthOverview(repository);
    market = await categories.create(
      name: 'Mercado',
      kind: EntryKind.expense,
      icon: CategoryIcon.cart,
    );
    salary = await categories.create(
      name: 'Salario',
      kind: EntryKind.income,
      icon: CategoryIcon.banknote,
    );
  });

  Future<Transaction> add(EntryKind kind, int pesos, String date) =>
      repository.create(
        TransactionInput(
          kind: kind,
          amount: Money(pesos),
          categoryId: kind == EntryKind.expense ? market.id : salary.id,
          date: LocalDate.parse(date),
        ),
      );

  Future<MonthOverview> overview(String month) =>
      watch(YearMonth.parse(month)).first;

  test('two empty months still emit: no previous month to compare', () async {
    final result = await overview('2026-11');

    expect(result.month, YearMonth(2026, 11));
    expect(result.current, MonthSummary.empty);
    expect(result.change, const NoPreviousMonth());
  });

  group('across the year: 2027-01 against 2026-12', () {
    test('with December empty there is nothing to compare', () async {
      await add(EntryKind.income, 1100000, '2027-01-01');

      final result = await overview('2027-01');

      expect(result.current.available, const Money(1100000));
      expect(result.previous, MonthSummary.empty);
      expect(result.change, const NoPreviousMonth());
    });

    test('1.000.000 on Dec 31 → 1.100.000 on Jan 1 is ↑ 10%', () async {
      await add(EntryKind.income, 1000000, '2026-12-31');
      await add(EntryKind.income, 1100000, '2027-01-01');

      final change = (await overview('2027-01')).change as PercentChange;

      expect(change.difference, const Money(100000));
      expect(change.base, const Money(1000000));
      expect(change.direction, ChangeDirection.up);
      expect(change.tenthsOfPercent, 100);
    });
  });

  group('soft-deleted transactions are left out', () {
    test('a previous month with only a deleted one counts as empty', () async {
      final gone = await add(EntryKind.income, 500000, '2026-10-10');
      await repository.delete(gone.id);
      await add(EntryKind.income, 800000, '2026-11-10');

      final result = await overview('2026-11');

      expect(result.previous, MonthSummary.empty);
      expect(result.change, const NoPreviousMonth());
    });

    test(
      'a deleted expense this month does not change the available',
      () async {
        await add(EntryKind.income, 1000000, '2026-10-10');
        await add(EntryKind.income, 1200000, '2026-11-10');
        final gone = await add(EntryKind.expense, 999999, '2026-11-11');
        await repository.delete(gone.id);

        final result = await overview('2026-11');

        expect(result.current.available, const Money(1200000));
        expect((result.change as PercentChange).tenthsOfPercent, 200);
      },
    );
  });

  test(
    'only the previous calendar month counts, not two months before',
    () async {
      await add(EntryKind.income, 1000000, '2026-09-30');
      await add(EntryKind.income, 1000000, '2026-11-10');

      final result = await overview('2026-11');

      expect(result.previous, MonthSummary.empty);
      expect(result.change, const NoPreviousMonth());
    },
  );

  test('a negative month against a positive one goes down', () async {
    await add(EntryKind.income, 465000, '2026-10-10');
    await add(EntryKind.expense, 320000, '2026-11-10');

    final change = (await overview('2026-11')).change as PercentChange;

    expect(change.direction, ChangeDirection.down);
    expect(change.tenthsOfPercent, 1688);
  });

  test(
    'emits again when either month changes, without resubscribing',
    () async {
      await add(EntryKind.income, 1100000, '2026-11-10');
      final changes = watch(YearMonth(2026, 11)).map((o) => o.change);
      final expectation = expectLater(
        changes,
        emitsInOrder([
          const NoPreviousMonth(),
          PercentChange(
            difference: const Money(100000),
            base: const Money(1000000),
          ),
          PercentChange(difference: Money.zero, base: const Money(1000000)),
        ]),
      );

      await pumpEventQueue();
      await add(EntryKind.income, 1000000, '2026-10-10');
      await pumpEventQueue();
      await add(EntryKind.expense, 100000, '2026-11-12');

      await expectation;
    },
  );

  test('cancelling stops both month streams', () async {
    final subscription = watch(YearMonth(2026, 11)).listen((_) {});
    await pumpEventQueue();

    await subscription.cancel();
    // A write after cancelling reaches nobody and throws nothing.
    await add(EntryKind.income, 1000, '2026-11-10');
  });
}
