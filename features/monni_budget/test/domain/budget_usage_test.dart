import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_budget/monni_budget.dart';

/// The usage of one category; fails the test when [limit] is not valid.
BudgetUsage _usage(int spent, int limit) => BudgetUsage.of(
  categoryId: 'food',
  spent: Money(spent),
  limit: Money(limit),
)!;

void main() {
  group('against a limit of \$ 650.000 (85 % is \$ 552.500)', () {
    for (final (spent, status, percent, label) in [
      (0, BudgetStatus.normal, 0, 'nothing spent'),
      (551850, BudgetStatus.normal, 84, '84.9 %'),
      (552499, BudgetStatus.normal, 84, '84.9998 %'),
      (552500, BudgetStatus.nearLimit, 85, 'exactly 85 %'),
      (649999, BudgetStatus.nearLimit, 99, '99.9998 %'),
      (650000, BudgetStatus.nearLimit, 100, 'exactly 100 %'),
      (650001, BudgetStatus.exceeded, 101, '100.0002 %'),
      (650650, BudgetStatus.exceeded, 101, '100.1 %'),
    ]) {
      test('$label: ${status.name}, shows $percent %', () {
        final usage = _usage(spent, 650000);

        expect(usage.status, status);
        expect(usage.displayPercent, percent);
      });
    }

    test('nothing spent leaves the whole limit', () {
      final usage = _usage(0, 650000);

      expect(usage.remaining, const Money(650000));
      expect(usage.overBy, Money.zero);
    });

    test('exactly at the limit: nothing left, nothing over', () {
      final usage = _usage(650000, 650000);

      expect(usage.remaining, Money.zero);
      expect(usage.overBy, Money.zero);
    });

    test('one peso over is exceeded by 1', () {
      expect(_usage(650001, 650000).overBy, const Money(1));
      expect(_usage(650650, 650000).overBy, const Money(650));
    });

    test('far over: 1.000 % and a negative remaining', () {
      final usage = _usage(6500000, 650000);

      expect(usage.status, BudgetStatus.exceeded);
      expect(usage.displayPercent, 1000);
      expect(usage.overBy, const Money(5850000));
      expect(usage.remaining, const Money(-5850000));
    });
  });

  test('«superó su tope por \$ 30.000»: 380.000 of 350.000 is 109 %', () {
    final usage = _usage(380000, 350000);

    expect(usage.status, BudgetStatus.exceeded);
    expect(usage.displayPercent, 109);
    expect(usage.overBy, const Money(30000));
  });

  test('a 112.4 % usage rounds up to 113 when exceeded', () {
    expect(_usage(1124, 1000).displayPercent, 113);
  });

  group('a limit of 1 peso', () {
    test('0 spent: normal, 0 %', () {
      expect(_usage(0, 1).status, BudgetStatus.normal);
      expect(_usage(0, 1).displayPercent, 0);
    });

    test('1 spent: near the limit, 100 %', () {
      expect(_usage(1, 1).status, BudgetStatus.nearLimit);
      expect(_usage(1, 1).displayPercent, 100);
    });

    test('2 spent: exceeded by 1, 200 %', () {
      final usage = _usage(2, 1);

      expect(usage.status, BudgetStatus.exceeded);
      expect(usage.displayPercent, 200);
      expect(usage.overBy, const Money(1));
    });
  });

  group('the largest amounts stay exact', () {
    test('max spent of a max limit: near the limit, 100 %', () {
      final usage = _usage(Money.maxPesos, Money.maxPesos);

      expect(usage.status, BudgetStatus.nearLimit);
      expect(usage.displayPercent, 100);
    });

    test('one peso under a max limit: near the limit, 99 %', () {
      final usage = _usage(Money.maxPesos - 1, Money.maxPesos);

      expect(usage.status, BudgetStatus.nearLimit);
      expect(usage.displayPercent, 99);
    });

    test('max spent of a 1-peso limit: exact percentage, no overflow', () {
      final usage = _usage(Money.maxPesos, 1);

      expect(usage.status, BudgetStatus.exceeded);
      expect(usage.displayPercent, Money.maxPesos * 100);
      expect(usage.overBy, const Money(Money.maxPesos - 1));
    });

    test('85 % of a max limit is decided with whole pesos', () {
      // 85 % of 999.999.999.999.999 is 849.999.999.999.999,15.
      expect(
        _usage(849999999999999, Money.maxPesos).status,
        BudgetStatus.normal,
      );
      expect(
        _usage(850000000000000, Money.maxPesos).status,
        BudgetStatus.nearLimit,
      );
    });
  });

  group('an invalid limit gives no usage, without dividing by zero', () {
    for (final limit in [0, -5000]) {
      test('limit $limit', () {
        expect(
          BudgetUsage.of(
            categoryId: 'food',
            spent: const Money(30000),
            limit: Money(limit),
          ),
          isNull,
        );
      });
    }
  });

  test('a negative spent is a programming error', () {
    expect(
      () => BudgetUsage.of(
        categoryId: 'food',
        spent: const Money(-1),
        limit: const Money(1000),
      ),
      throwsAssertionError,
    );
  });

  test('equality and toString', () {
    expect(_usage(1000, 2000), _usage(1000, 2000));
    expect(_usage(1000, 2000), isNot(_usage(1000, 3000)));
    expect(_usage(1000, 2000).hashCode, _usage(1000, 2000).hashCode);
    expect(
      _usage(1000, 2000).toString(),
      'BudgetUsage(food, spent 1000, limit 2000)',
    );
  });
}
