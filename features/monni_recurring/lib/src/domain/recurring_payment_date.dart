import 'package:core/core.dart';

/// The day a payment is recorded on. It always falls in the month being
/// paid, so the payment counts there in Movimientos, Disponible and
/// Presupuesto, whatever day it is today.
abstract final class RecurringPaymentDate {
  /// Today while [month] is the current one; the last day of [month] once
  /// it has passed (paying November on December 1 records November 30).
  /// Null for a month that has not started: it cannot be paid yet.
  static LocalDate? of(YearMonth month, LocalDate today) {
    final current = today.yearMonth;
    if (month == current) return today;
    if (month.compareTo(current) < 0) return month.lastDay;
    return null;
  }
}
