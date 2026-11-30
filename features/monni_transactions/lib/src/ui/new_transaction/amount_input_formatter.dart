import 'package:core/core.dart';
import 'package:flutter/services.dart';

/// Keeps the amount field as whole pesos with dot separators while the
/// user types or pastes: `1344400` becomes `1.344.400`.
///
/// No decimals: a pasted `1344400,50` keeps `1.344.400`. Leading zeros go
/// away and a lone `0` leaves the field empty. Text with letters, or more
/// than [maxDigits] digits, is rejected and the field keeps its old value.
class AmountInputFormatter extends TextInputFormatter {
  /// Creates the formatter.
  const AmountInputFormatter();

  /// Most digits accepted: 999.999.999.999 pesos.
  static const int maxDigits = 12;

  static const MoneyFormat _format = MoneyFormat();
  static final RegExp _allowed = RegExp(r'^[0-9.,$\s ]*$');
  static final RegExp _nonDigits = RegExp('[^0-9]');
  static final RegExp _leadingZeros = RegExp('^0+');

  /// The formatted text for [input], or null to reject it.
  static String? formatText(String input) {
    if (!_allowed.hasMatch(input)) return null;
    final whole = input.split(',').first;
    final digits = whole
        .replaceAll(_nonDigits, '')
        .replaceFirst(_leadingZeros, '');
    if (digits.isEmpty) return '';
    if (digits.length > maxDigits) return null;
    return _format.formatNumber(Money(int.parse(digits)));
  }

  /// The amount in [text] (as shown in the field), or null when empty.
  static Money? amountOf(String text) => switch (_format.parse(text)) {
    MoneyParsed(:final money) when money.isPositive => money,
    _ => null,
  };

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = formatText(newValue.text);
    if (text == null) return oldValue;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
