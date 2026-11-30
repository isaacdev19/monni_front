import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_transactions/monni_transactions.dart';

Matcher _throwsAmount(AmountProblem problem) => throwsA(
  isA<TransactionAmountInvalid>().having((f) => f.problem, 'problem', problem),
);

void main() {
  test('amount must be greater than zero (0 and -1 rejected, 1 accepted)', () {
    expect(
      () => TransactionRules.checkAmount(Money.zero),
      _throwsAmount(AmountProblem.tooSmall),
    );
    expect(
      () => TransactionRules.checkAmount(const Money(-1)),
      _throwsAmount(AmountProblem.tooSmall),
    );
    expect(() => TransactionRules.checkAmount(const Money(1)), returnsNormally);
  });

  test('amount up to Money.maxPesos is accepted, one more is rejected', () {
    expect(
      () => TransactionRules.checkAmount(const Money(Money.maxPesos)),
      returnsNormally,
    );
    expect(
      () => TransactionRules.checkAmount(const Money(Money.maxPesos + 1)),
      _throwsAmount(AmountProblem.tooLarge),
    );
  });

  test('note is trimmed and blank notes become null', () {
    expect(TransactionRules.cleanNote('  Almuerzo  '), 'Almuerzo');
    expect(TransactionRules.cleanNote('   '), isNull);
    expect(TransactionRules.cleanNote(''), isNull);
    expect(TransactionRules.cleanNote(null), isNull);
  });

  test('note accepts 140 characters and rejects 141', () {
    final longest = 'ñ' * TransactionRules.maxNoteLength;

    expect(TransactionRules.cleanNote('  $longest  '), longest);
    expect(
      () => TransactionRules.cleanNote('${longest}a'),
      throwsA(isA<TransactionNoteTooLong>()),
    );
  });
}
