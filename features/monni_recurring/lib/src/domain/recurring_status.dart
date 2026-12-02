import 'package:core/core.dart';

/// Where a fixed item stands in a month.
enum RecurringStatus {
  /// Its due date has not come yet.
  pending,

  /// It is due today.
  dueToday,

  /// Its due date passed and it was not paid. Past months count too.
  overdue,

  /// It was paid that month, whatever the date.
  paid;

  /// The status of an item due on [dueDate], seen on [today]: paid always
  /// wins; otherwise it depends only on the dates, so a past month without
  /// a payment is overdue and a future month is pending.
  ///
  /// [today] comes from the caller (the screen reads the clock), which keeps
  /// this pure and lets tests fix the day.
  static RecurringStatus of({
    required LocalDate dueDate,
    required LocalDate today,
    required bool isPaid,
  }) {
    if (isPaid) return paid;
    if (today == dueDate) return dueToday;
    return today.isAfter(dueDate) ? overdue : pending;
  }
}
