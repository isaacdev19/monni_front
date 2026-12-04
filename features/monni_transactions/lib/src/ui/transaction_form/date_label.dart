import 'package:core/core.dart';
import 'package:l10n/l10n.dart';

/// Text of the date row: «Hoy, 4 de noviembre», «Ayer, 3 de noviembre»,
/// «2 de noviembre», or with the year for another year.
String dateLabel(LocalDate date, LocalDate today, AppLocalizations l10n) {
  final value = DateTime(date.year, date.month, date.day);
  final yesterday = LocalDate.fromDateTime(
    DateTime(today.year, today.month, today.day - 1),
  );
  if (date == today) return l10n.transactionsNewDateToday(value);
  if (date == yesterday) return l10n.transactionsNewDateYesterday(value);
  if (date.year == today.year) return l10n.transactionsNewDateOther(value);
  return l10n.transactionsNewDateOtherYear(value);
}
