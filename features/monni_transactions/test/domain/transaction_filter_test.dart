import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_transactions/monni_transactions.dart';

void main() {
  test('all accepts both kinds; expenses and incomes accept only theirs', () {
    expect(TransactionFilter.all.kind, isNull);
    expect(TransactionFilter.all.accepts(EntryKind.expense), isTrue);
    expect(TransactionFilter.all.accepts(EntryKind.income), isTrue);

    expect(TransactionFilter.expenses.kind, EntryKind.expense);
    expect(TransactionFilter.expenses.accepts(EntryKind.expense), isTrue);
    expect(TransactionFilter.expenses.accepts(EntryKind.income), isFalse);

    expect(TransactionFilter.incomes.kind, EntryKind.income);
    expect(TransactionFilter.incomes.accepts(EntryKind.income), isTrue);
    expect(TransactionFilter.incomes.accepts(EntryKind.expense), isFalse);
  });
}
