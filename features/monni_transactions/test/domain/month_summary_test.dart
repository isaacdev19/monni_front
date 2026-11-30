import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/transactions.dart';

void main() {
  test('zero transactions give zero income, expenses and available', () {
    final summary = MonthSummary.fromTransactions(const []);

    expect(summary, MonthSummary.empty);
    expect(summary.income, Money.zero);
    expect(summary.expenses, Money.zero);
    expect(summary.available, Money.zero);
  });

  test('only income', () {
    final summary = MonthSummary.fromTransactions([
      transaction(kind: EntryKind.income, pesos: 3800000),
      transaction(kind: EntryKind.income, pesos: 200000),
    ]);

    expect(summary.income, const Money(4000000));
    expect(summary.expenses, Money.zero);
    expect(summary.available, const Money(4000000));
  });

  test('only expenses gives a negative available', () {
    final summary = MonthSummary.fromTransactions([
      transaction(pesos: 185400),
      transaction(pesos: 18200),
    ]);

    expect(summary.income, Money.zero);
    expect(summary.expenses, const Money(203600));
    expect(summary.available, const Money(-203600));
  });

  test('expenses larger than income give a negative available', () {
    final summary = MonthSummary.fromTransactions([
      transaction(kind: EntryKind.income, pesos: 1000000),
      transaction(pesos: 1250000),
    ]);

    expect(summary.available, const Money(-250000));
    expect(summary.available.isNegative, isTrue);
  });

  test('mixed transactions sum by kind', () {
    final summary = MonthSummary.fromTransactions([
      transaction(kind: EntryKind.income, pesos: 3800000),
      transaction(pesos: 185400),
      transaction(pesos: 34500),
      transaction(kind: EntryKind.income, pesos: 1),
    ]);

    expect(summary.income, const Money(3800001));
    expect(summary.expenses, const Money(219900));
    expect(summary.available, const Money(3580101));
  });

  test('deleted transactions are ignored', () {
    final summary = MonthSummary.fromTransactions([
      transaction(kind: EntryKind.income, pesos: 500000),
      transaction(kind: EntryKind.income, pesos: 900000, deleted: true),
      transaction(pesos: 100000),
      transaction(pesos: 700000, deleted: true),
    ]);

    expect(summary.income, const Money(500000));
    expect(summary.expenses, const Money(100000));
  });

  test('several Money.maxPesos amounts add up exactly', () {
    final summary = MonthSummary.fromTransactions([
      for (var i = 0; i < 1000; i++)
        transaction(kind: EntryKind.income, pesos: Money.maxPesos),
      transaction(pesos: Money.maxPesos),
    ]);

    expect(summary.income, const Money(Money.maxPesos * 1000));
    expect(summary.income.pesos, 999999999999999000);
    expect(summary.available, const Money(Money.maxPesos * 999));
  });
}
