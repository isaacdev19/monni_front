import 'package:flutter_test/flutter_test.dart';
import 'package:monni_transactions/monni_transactions.dart';

void main() {
  test('the edit route carries the id, encoded', () {
    expect(transactionEditRoute('abc-1'), '/transactions/abc-1/edit');
    expect(transactionEditRoute('a/b c'), '/transactions/a%2Fb%20c/edit');
    expect(transactionEditPath, '/transactions/:id/edit');
  });
}
