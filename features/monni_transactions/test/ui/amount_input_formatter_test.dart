import 'package:core/core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_transactions/src/ui/amount_input_formatter.dart';

TextEditingValue _value(String text) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: text.length),
);

/// Applies the formatter as if [typed] replaced [before].
String _edit(String before, String typed) => const AmountInputFormatter()
    .formatEditUpdate(_value(before), _value(typed))
    .text;

void main() {
  group('typing', () {
    test('empty stays empty and has no amount', () {
      expect(_edit('', ''), '');
      expect(AmountInputFormatter.amountOf(''), isNull);
    });

    test('a lone 0 leaves the field empty', () {
      expect(_edit('', '0'), '');
      expect(_edit('', '000'), '');
    });

    test('leading zeros go away', () {
      expect(_edit('', '007'), '7');
      expect(_edit('', '0045000'), '45.000');
    });

    test('groups thousands with dots while typing', () {
      expect(_edit('', '1344400'), '1.344.400');
      expect(_edit('1.344', '1.3445'), '13.445');
      expect(AmountInputFormatter.amountOf('1.344.400'), const Money(1344400));
    });

    test('deleting a digit regroups', () {
      expect(_edit('1.344.400', '1.344.40'), '134.440');
    });

    test('a 13th digit is rejected and the field keeps its value', () {
      expect(_edit('999.999.999.999', '999.999.999.9999'), '999.999.999.999');
      expect(_edit('', '1234567890123'), '');
    });

    test('a decimal comma is ignored', () {
      expect(_edit('1.344', '1.344,'), '1.344');
    });

    test('the cursor ends at the end of the text', () {
      final result = const AmountInputFormatter().formatEditUpdate(
        _value(''),
        const TextEditingValue(
          text: '1344400',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );

      expect(result.selection, const TextSelection.collapsed(offset: 9));
    });
  });

  group('pasting', () {
    test(r'$ 1.344.400 keeps the number', () {
      expect(_edit('', r'$ 1.344.400'), '1.344.400');
      expect(_edit('', '\$ 1.344.400'), '1.344.400');
    });

    test('1344400,50 drops the decimals', () {
      expect(_edit('', '1344400,50'), '1.344.400');
    });

    test('text with letters is rejected', () {
      expect(_edit('5.000', 'abc'), '5.000');
      expect(_edit('', '12abc'), '');
    });

    test('a very long number is rejected', () {
      expect(_edit('1.000', '9' * 40), '1.000');
    });
  });

  test('amountOf ignores zero', () {
    expect(AmountInputFormatter.amountOf('0'), isNull);
    expect(AmountInputFormatter.amountOf('7'), const Money(7));
  });

  group('keepZero', () {
    String edit(String before, String typed) =>
        const AmountInputFormatter(keepZero: true)
            .formatEditUpdate(
              TextEditingValue(text: before),
              TextEditingValue(text: typed),
            )
            .text;

    test('a lone 0 stays, so the form can say it is not valid', () {
      expect(edit('', '0'), '0');
      expect(edit('6', '0'), '0');
      expect(AmountInputFormatter.formatText('000', keepZero: true), '0');
    });

    test('leading zeros still go away', () {
      expect(edit('0', '05'), '5');
      expect(edit('0', '0650000'), '650.000');
    });

    test('empty stays empty', () {
      expect(edit('0', ''), '');
    });

    test('without it, a lone 0 empties the field as before', () {
      expect(AmountInputFormatter.formatText('0'), '');
    });
  });
}
