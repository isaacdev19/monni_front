import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_transactions/monni_transactions.dart';

/// A month that ends with [available] pesos, made of one income and one
/// expense so it always has transactions.
MonthSummary _closing(int available) => available >= 0
    ? MonthSummary(
        income: Money(available + 500000),
        expenses: const Money(500000),
      )
    : MonthSummary(
        income: const Money(500000),
        expenses: Money(500000 - available),
      );

PercentChange _percent(AvailableChange change) => change as PercentChange;

void main() {
  test('a normal month that goes up: 2.265.000 → 2.455.600 is ↑ 8,4%', () {
    final change = AvailableChange.between(
      const MonthSummary(income: Money(4000000), expenses: Money(1735000)),
      const MonthSummary(income: Money(4000000), expenses: Money(1544400)),
    );

    expect(
      change,
      PercentChange(
        difference: const Money(190600),
        base: const Money(2265000),
      ),
    );
    expect(_percent(change).direction, ChangeDirection.up);
    expect(_percent(change).tenthsOfPercent, 84);
  });

  test('a normal month that goes down: 2.590.000 → 2.455.600 is ↓ 5,2%', () {
    final change = _percent(
      AvailableChange.between(_closing(2590000), _closing(2455600)),
    );

    expect(change.difference, const Money(-134400));
    expect(change.direction, ChangeDirection.down);
    expect(change.tenthsOfPercent, 52);
  });

  test('an empty previous month has nothing to compare with', () {
    expect(
      AvailableChange.between(MonthSummary.empty, _closing(2455600)),
      const NoPreviousMonth(),
    );
    expect(MonthSummary.empty.hasTransactions, isFalse);
  });

  group('a previous month that closed at 0 gives the difference in pesos', () {
    final zero = _closing(0);

    test('up', () {
      final change = AvailableChange.between(zero, _closing(150000));
      expect(change, const ChangeFromZero(Money(150000)));
      expect((change as ChangeFromZero).direction, ChangeDirection.up);
    });

    test('down', () {
      final change = AvailableChange.between(zero, _closing(-80000));
      expect(change, const ChangeFromZero(Money(-80000)));
      expect((change as ChangeFromZero).direction, ChangeDirection.down);
    });

    test('flat', () {
      final change = AvailableChange.between(zero, _closing(0));
      expect(change, const ChangeFromZero(Money.zero));
      expect((change as ChangeFromZero).direction, ChangeDirection.flat);
    });

    test('a zero month with transactions is not an empty month', () {
      expect(zero.available, Money.zero);
      expect(zero.hasTransactions, isTrue);
    });
  });

  group('a negative base uses its absolute value', () {
    test('−200.000 → −100.000 is ↑ 50%, not −50%', () {
      final change = _percent(
        AvailableChange.between(_closing(-200000), _closing(-100000)),
      );
      expect(change.base, const Money(200000));
      expect(change.direction, ChangeDirection.up);
      expect(change.tenthsOfPercent, 500);
    });

    test('−200.000 → +100.000 is ↑ 150%', () {
      final change = _percent(
        AvailableChange.between(_closing(-200000), _closing(100000)),
      );
      expect(change.direction, ChangeDirection.up);
      expect(change.tenthsOfPercent, 1500);
    });

    test('both negative and worse: −100.000 → −300.000 is ↓ 200%', () {
      final change = _percent(
        AvailableChange.between(_closing(-100000), _closing(-300000)),
      );
      expect(change.difference, const Money(-200000));
      expect(change.direction, ChangeDirection.down);
      expect(change.tenthsOfPercent, 2000);
    });
  });

  test('a negative current month: 465.000 → −320.000 is ↓ 168,8%', () {
    final change = _percent(
      AvailableChange.between(_closing(465000), _closing(-320000)),
    );
    expect(change.difference, const Money(-785000));
    expect(change.direction, ChangeDirection.down);
    expect(change.tenthsOfPercent, 1688);
  });

  test('no change is flat at 0', () {
    final change = _percent(
      AvailableChange.between(_closing(1000000), _closing(1000000)),
    );
    expect(change.direction, ChangeDirection.flat);
    expect(change.tenthsOfPercent, 0);
  });

  group('rounding to one decimal, half up', () {
    test('8,45% → 8,5%', () {
      final change = _percent(
        AvailableChange.between(_closing(200000), _closing(216900)),
      );
      expect(change.tenthsOfPercent, 85);
    });

    test('8,4495% → 8,4%', () {
      final change = _percent(
        AvailableChange.between(_closing(200000), _closing(216899)),
      );
      expect(change.tenthsOfPercent, 84);
    });

    test('down rounds the magnitude the same way: −8,45% → 8,5%', () {
      final change = _percent(
        AvailableChange.between(_closing(200000), _closing(183100)),
      );
      expect(change.direction, ChangeDirection.down);
      expect(change.tenthsOfPercent, 85);
    });

    test('a tiny change rounds to 0 but keeps its direction', () {
      final change = _percent(
        AvailableChange.between(_closing(10000000), _closing(10001000)),
      );
      expect(change.direction, ChangeDirection.up);
      expect(change.tenthsOfPercent, 0);
      expect(
        const PercentFormat().tenths(
          change.tenthsOfPercent,
          changed: change.direction != ChangeDirection.flat,
        ),
        '<0,1%',
      );
    });
  });

  test('the largest amounts give exact tenths, without overflow', () {
    final change = _percent(
      AvailableChange.between(
        const MonthSummary(income: Money.zero, expenses: Money(Money.maxPesos)),
        const MonthSummary(income: Money(Money.maxPesos), expenses: Money.zero),
      ),
    );
    expect(change.difference, const Money(2 * Money.maxPesos));
    expect(change.base, const Money(Money.maxPesos));
    expect(change.tenthsOfPercent, 2000);

    // A one-peso base: 2·10^15 times bigger.
    final huge = _percent(
      AvailableChange.between(_closing(1), _closing(Money.maxPesos)),
    );
    expect(huge.tenthsOfPercent, (Money.maxPesos - 1) * 1000);
    expect(const PercentFormat().tenths(huge.tenthsOfPercent), '>999%');
  });

  test('ChangeDirection comes from the difference in pesos', () {
    expect(ChangeDirection.of(1), ChangeDirection.up);
    expect(ChangeDirection.of(-1), ChangeDirection.down);
    expect(ChangeDirection.of(0), ChangeDirection.flat);
  });
}
