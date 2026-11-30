import 'package:flutter_test/flutter_test.dart';
import 'package:monni_categories/monni_categories.dart';

void main() {
  test('every icon round trips through its key', () {
    for (final icon in CategoryIcon.values) {
      expect(CategoryIcon.fromKey(icon.name), icon);
    }
  });

  test('an unknown key falls back to receipt', () {
    expect(CategoryIcon.fromKey('ticket'), CategoryIcon.receipt);
    expect(CategoryIcon.fromKey(''), CategoryIcon.receipt);
  });
}
