import 'package:core/core.dart';
import 'package:l10n/l10n.dart';

/// Heading of a day on Movimientos: «Hoy», «Ayer», «2 de noviembre», or
/// with the year for a day of another year.
///
/// «Ayer» is the calendar day before [today], never computed in UTC.
String dayLabel(LocalDate date, LocalDate today, AppLocalizations l10n) {
  final yesterday = LocalDate.fromDateTime(
    DateTime(today.year, today.month, today.day - 1),
  );
  if (date == today) return l10n.transactionsDayToday;
  if (date == yesterday) return l10n.transactionsDayYesterday;
  final value = DateTime(date.year, date.month, date.day);
  if (date.year == today.year) return l10n.transactionsDayOther(value);
  return l10n.transactionsDayOtherYear(value);
}
