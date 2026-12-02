import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_recurring/monni_recurring.dart';

final _nov = YearMonth(2026, 11);

Set<RecurringProblem> _check({
  String name = 'Arriendo',
  Money amount = const Money(1250000),
  int dayOfMonth = 5,
  YearMonth? start,
  YearMonth? end,
}) => RecurringRules.check(
  name: name,
  amount: amount,
  dayOfMonth: dayOfMonth,
  startMonth: start ?? _nov,
  endMonth: end,
);

void main() {
  test('a valid item has no problems', () {
    expect(_check(), isEmpty);
  });

  group('name', () {
    test('trims and joins inner spaces', () {
      expect(
        RecurringRules.normalizeName('  Arriendo   casa \t'),
        'Arriendo casa',
      );
    });

    test('empty or only spaces: nameEmpty', () {
      expect(_check(name: ''), {RecurringProblem.nameEmpty});
      expect(_check(name: '   '), {RecurringProblem.nameEmpty});
    });

    test('40 characters fit, 41 do not', () {
      expect(_check(name: 'a' * 40), isEmpty);
      expect(_check(name: 'a' * 41), {RecurringProblem.nameTooLong});
    });

    test('counts characters, not code units: accents and emoji', () {
      expect(_check(name: 'é' * 40), isEmpty);
      expect(_check(name: '🏠' * 40), isEmpty);
      expect(_check(name: '🏠' * 41), {RecurringProblem.nameTooLong});
    });

    test('outer spaces do not count toward the limit', () {
      expect(_check(name: '  ${'a' * 40}  '), isEmpty);
    });
  });

  group('amount', () {
    test('0 and -1: amountNotPositive', () {
      expect(_check(amount: Money.zero), {RecurringProblem.amountNotPositive});
      expect(_check(amount: const Money(-1)), {
        RecurringProblem.amountNotPositive,
      });
    });

    test('1 and maxPesos are fine', () {
      expect(_check(amount: const Money(1)), isEmpty);
      expect(_check(amount: const Money(Money.maxPesos)), isEmpty);
    });

    test('maxPesos + 1: amountTooLarge', () {
      expect(_check(amount: const Money(Money.maxPesos + 1)), {
        RecurringProblem.amountTooLarge,
      });
    });
  });

  group('day of the month', () {
    test('1 and 31 are fine', () {
      expect(_check(dayOfMonth: 1), isEmpty);
      expect(_check(dayOfMonth: 31), isEmpty);
    });

    test('0 and 32: dayOutOfRange', () {
      expect(_check(dayOfMonth: 0), {RecurringProblem.dayOutOfRange});
      expect(_check(dayOfMonth: 32), {RecurringProblem.dayOutOfRange});
    });
  });

  group('month range', () {
    test('same month and no end are fine', () {
      expect(_check(start: _nov, end: _nov), isEmpty);
      expect(_check(start: _nov), isEmpty);
    });

    test('across the new year is fine', () {
      expect(
        _check(start: YearMonth(2026, 12), end: YearMonth(2027, 1)),
        isEmpty,
      );
    });

    test('end before start: endBeforeStart', () {
      expect(_check(start: YearMonth(2026, 12), end: _nov), {
        RecurringProblem.endBeforeStart,
      });
      expect(_check(start: YearMonth(2027, 1), end: YearMonth(2026, 12)), {
        RecurringProblem.endBeforeStart,
      });
    });
  });

  test('several problems come back together', () {
    expect(_check(name: ' ', amount: Money.zero, dayOfMonth: 32), {
      RecurringProblem.nameEmpty,
      RecurringProblem.amountNotPositive,
      RecurringProblem.dayOutOfRange,
    });
  });

  group('failures', () {
    test('RecurringItemInvalid keeps every problem and cannot be changed', () {
      final failure = RecurringItemInvalid({
        RecurringProblem.nameEmpty,
        RecurringProblem.dayOutOfRange,
      });

      expect(failure, isA<RecurringFailure>());
      expect(failure.problems, {
        RecurringProblem.nameEmpty,
        RecurringProblem.dayOutOfRange,
      });
      expect(failure.problems.clear, throwsUnsupportedError);
      expect(failure.toString(), contains('nameEmpty'));
    });

    test('RecurringItemNotFound carries the id', () {
      const failure = RecurringItemNotFound('rent');

      expect(failure, isA<RecurringFailure>());
      expect(failure.id, 'rent');
    });
  });
}
