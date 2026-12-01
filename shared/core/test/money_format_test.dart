import 'package:core/core.dart';
import 'package:test/test.dart';

/// Non-breaking space between the symbol and the number.
const nbsp = '\u00A0';

void main() {
  const format = MoneyFormat();
  const minus = '−';

  group('MoneyFormat.formatSigned', () {
    test('positive amounts get a plus sign', () {
      expect(
        format.formatSigned(const Money(3561900)),
        '+$nbsp\$${nbsp}3.561.900',
      );
    });

    test('negative amounts get a minus sign (U+2212), not a hyphen', () {
      expect(
        format.formatSigned(const Money(-106800)),
        '$minus$nbsp\$${nbsp}106.800',
      );
    });

    test('zero has no sign', () {
      expect(format.formatSigned(Money.zero), '\$${nbsp}0');
    });

    test('the largest amounts keep every digit', () {
      expect(
        format.formatSigned(const Money(-Money.maxPesos)),
        '$minus$nbsp\$${nbsp}999.999.999.999.999',
      );
      expect(
        format.formatSigned(const Money(Money.maxPesos)),
        '+$nbsp\$${nbsp}999.999.999.999.999',
      );
    });
  });

  group('MoneyFormat.format', () {
    test('formats the reference amount as "\$ 1.344.400"', () {
      expect(format.format(const Money(1344400)), '\$${nbsp}1.344.400');
    });

    test('formats zero', () {
      expect(format.format(Money.zero), '\$${nbsp}0');
    });

    test('formats small amounts without grouping', () {
      expect(format.format(const Money(5)), '\$${nbsp}5');
      expect(format.format(const Money(999)), '\$${nbsp}999');
    });

    test('groups thousands with dots', () {
      expect(format.format(const Money(1000)), '\$${nbsp}1.000');
    });

    test('formats large amounts exactly', () {
      expect(
        format.format(const Money(1000000000000)),
        '\$${nbsp}1.000.000.000.000',
      );
      expect(
        format.format(const Money(Money.maxPesos)),
        '\$${nbsp}999.999.999.999.999',
      );
    });

    test('formats negative amounts with the sign first', () {
      expect(format.format(const Money(-50000)), '-\$${nbsp}50.000');
    });
  });

  group('MoneyFormat.formatNumber', () {
    const format = MoneyFormat();

    test('groups thousands with dots and has no symbol', () {
      expect(format.formatNumber(Money.zero), '0');
      expect(format.formatNumber(const Money(7)), '7');
      expect(format.formatNumber(const Money(1344400)), '1.344.400');
      expect(
        format.formatNumber(const Money(Money.maxPesos)),
        '999.999.999.999.999',
      );
      expect(format.formatNumber(const Money(-34500)), '-34.500');
    });

    test('round trips through parse', () {
      for (final pesos in [0, 1, 999, 1000, 1344400, 999999999999]) {
        final text = format.formatNumber(Money(pesos));
        expect(format.parse(text), MoneyParsed(Money(pesos)), reason: text);
      }
    });
  });

  group('MoneyFormat.parse accepts', () {
    final cases = <String, int>{
      '1.344.400': 1344400,
      '1344400': 1344400,
      '\$ 1.344.400': 1344400,
      '\$1.344.400': 1344400,
      '\$${nbsp}1.344.400': 1344400,
      '  1 344 400 ': 1344400,
      '1.000': 1000,
      '999': 999,
      '0': 0,
      '000': 0,
      '999.999.999.999.999': Money.maxPesos,
    };
    for (final MapEntry(key: input, value: pesos) in cases.entries) {
      test('"$input" -> $pesos', () {
        expect(format.parse(input), MoneyParsed(Money(pesos)));
      });
    }

    test('round-trips its own output', () {
      const money = Money(1344400);
      expect(format.parse(format.format(money)), const MoneyParsed(money));
    });
  });

  group('MoneyFormat.parse empty', () {
    for (final input in ['', '   ', '\$', ' \$ ', nbsp]) {
      test('"$input" is empty', () {
        expect(format.parse(input), const MoneyEmpty());
      });
    }
  });

  group('MoneyFormat.parse rejects', () {
    final cases = <String, MoneyParseError>{
      'abc': MoneyParseError.invalidCharacters,
      '12a': MoneyParseError.invalidCharacters,
      '1,5': MoneyParseError.invalidCharacters,
      '1.344,00': MoneyParseError.invalidCharacters,
      '-5': MoneyParseError.invalidCharacters,
      '5\$': MoneyParseError.invalidCharacters,
      '\$\$5': MoneyParseError.invalidCharacters,
      '1.34.400': MoneyParseError.badGrouping,
      '1.3444.00': MoneyParseError.badGrouping,
      '1344.400.': MoneyParseError.badGrouping,
      '.500': MoneyParseError.badGrouping,
      '500.': MoneyParseError.badGrouping,
      '1..000': MoneyParseError.badGrouping,
      '1000.000': MoneyParseError.badGrouping,
      '1000000000000000': MoneyParseError.tooLarge,
      '1.000.000.000.000.000': MoneyParseError.tooLarge,
      '99999999999999999999999999': MoneyParseError.tooLarge,
    };
    for (final MapEntry(key: input, value: error) in cases.entries) {
      test('"$input" -> ${error.name}', () {
        expect(format.parse(input), MoneyInvalid(error));
      });
    }
  });
}
