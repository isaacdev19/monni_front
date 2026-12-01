import 'package:core/core.dart';
import 'package:test/test.dart';

void main() {
  const format = PercentFormat();

  test('one decimal with a comma', () {
    expect(format.tenths(84), '8,4%');
    expect(format.tenths(52), '5,2%');
    expect(format.tenths(5), '0,5%');
    expect(format.tenths(1688), '168,8%');
  });

  test('a whole number drops ",0" (Figma "31%")', () {
    expect(format.tenths(310), '31%');
    expect(format.tenths(500), '50%');
  });

  test('no change is "0%"', () {
    expect(format.tenths(0), '0%');
  });

  test('a change that rounds to zero is "<0,1%"', () {
    expect(format.tenths(0, changed: true), '<0,1%');
    expect(format.tenths(1, changed: true), '0,1%');
  });

  test('up to 999,9% in full; above it ">999%"', () {
    expect(format.tenths(9999), '999,9%');
    expect(format.tenths(10000), '>999%');
    expect(format.tenths(123456789), '>999%');
  });
}
