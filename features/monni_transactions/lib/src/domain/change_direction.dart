/// Which way a value moved compared with the previous period.
///
/// It comes from the difference in pesos, never from the sign of a
/// percentage, so the arrow and the color always agree with the number.
enum ChangeDirection {
  /// The difference is greater than zero.
  up,

  /// The difference is less than zero.
  down,

  /// The difference is exactly zero.
  flat;

  /// The direction of a [difference] in pesos.
  static ChangeDirection of(int difference) => difference > 0
      ? up
      : difference < 0
      ? down
      : flat;
}
