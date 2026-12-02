import 'package:core/core.dart';
import 'package:monni_recurring/src/domain/recurring_schedule.dart';

/// What can be wrong with a recurring item. The form shows each one on
/// its row.
enum RecurringProblem {
  /// The name is empty after trimming.
  nameEmpty,

  /// The name is longer than [RecurringRules.maxNameLength].
  nameTooLong,

  /// The amount is zero or negative.
  amountNotPositive,

  /// The amount is above `Money.maxPesos`.
  amountTooLarge,

  /// The day of the month is not 1 to 31.
  dayOutOfRange,

  /// The last month comes before the first one.
  endBeforeStart,
}

/// Rules a recurring item must follow before it is saved. The database
/// checks the same, but here every problem comes back at once, as the
/// form shows them (Figma 51:1587).
abstract final class RecurringRules {
  /// Longest name, in characters. Names may repeat (two «Arriendo»).
  static const int maxNameLength = 40;

  static final RegExp _spaces = RegExp(r'\s+');

  /// Trims [raw] and joins repeated inner spaces: «  Arriendo   casa » →
  /// «Arriendo casa». Save the name this way.
  static String normalizeName(String raw) =>
      raw.trim().replaceAll(_spaces, ' ');

  static const Map<String, String> _accents = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
  };

  /// Key that sorts names without case or accents: «Énfasis» → «enfasis».
  /// `ñ` stays: it is its own letter.
  static String nameKey(String name) {
    final buffer = StringBuffer();
    for (final char in normalizeName(name).toLowerCase().split('')) {
      buffer.write(_accents[char] ?? char);
    }
    return buffer.toString();
  }

  /// Every rule [name], [amount], [dayOfMonth] and the month range break;
  /// empty when the item is valid. [name] is normalized first.
  static Set<RecurringProblem> check({
    required String name,
    required Money amount,
    required int dayOfMonth,
    required YearMonth startMonth,
    YearMonth? endMonth,
  }) {
    final normalized = normalizeName(name);
    final end = endMonth;
    return {
      if (normalized.isEmpty) RecurringProblem.nameEmpty,
      if (normalized.runes.length > maxNameLength) RecurringProblem.nameTooLong,
      if (!amount.isPositive) RecurringProblem.amountNotPositive,
      if (amount.pesos > Money.maxPesos) RecurringProblem.amountTooLarge,
      if (dayOfMonth < RecurringSchedule.firstDay ||
          dayOfMonth > RecurringSchedule.lastDay)
        RecurringProblem.dayOutOfRange,
      if (end != null && end.compareTo(startMonth) < 0)
        RecurringProblem.endBeforeStart,
    };
  }
}
