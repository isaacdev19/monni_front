/// Formats a percentage given in tenths of a point, Spanish style: `8,4%`.
///
/// The value arrives already rounded (see `PercentChange.tenthsOfPercent`
/// in monni_transactions), so no `double` is involved.
final class PercentFormat {
  /// Creates the formatter. It holds no state.
  const PercentFormat();

  /// Largest value shown in full: 999,9%.
  static const int maxTenths = 9999;

  /// Formats [tenths] (84 is 8,4%) with one decimal and a comma, dropping a
  /// `,0`: 84 → `8,4%`, 310 → `31%`, 0 → `0%`.
  ///
  /// When [changed] is true and the value rounds to 0, it reads `<0,1%`, so
  /// an arrow is never shown next to `0%`. Above [maxTenths] it reads
  /// `>999%`, so a tiny base does not blow up the pill.
  String tenths(int tenths, {bool changed = false}) {
    assert(tenths >= 0, 'Pass the magnitude; the direction goes apart.');
    if (tenths == 0 && changed) return '<0,1%';
    if (tenths > maxTenths) return '>999%';
    final whole = tenths ~/ 10;
    final decimal = tenths % 10;
    return decimal == 0 ? '$whole%' : '$whole,$decimal%';
  }
}
