import 'package:core/core.dart';
import 'package:monni_transactions/src/domain/transaction.dart';

/// The transactions of one calendar day and their net total.
final class DayGroup {
  /// Creates the group. [transactions] must not be empty.
  DayGroup({
    required this.date,
    required List<Transaction> transactions,
    required this.net,
  }) : assert(transactions.isNotEmpty, 'A day group needs transactions.'),
       transactions = List.unmodifiable(transactions);

  /// The calendar day of every transaction in the group.
  final LocalDate date;

  /// The day's transactions, the most recently created first.
  final List<Transaction> transactions;

  /// Incomes minus expenses of the group. Negative when the day spent more
  /// than it earned; zero when they match.
  final Money net;

  /// Groups [transactions] by their calendar `date`, newest day first.
  ///
  /// Within a day the most recently created comes first (`createdAt`
  /// descending, then `id` descending). Soft-deleted transactions are left
  /// out, and days without transactions get no group. The day comes from
  /// `date`, never from `createdAt`, so the time zone cannot move a
  /// transaction to another day. The input order does not matter.
  static List<DayGroup> groupByDay(Iterable<Transaction> transactions) {
    final sorted = transactions.where((t) => !t.isDeleted).toList()
      ..sort(_newestFirst);
    final groups = <DayGroup>[];
    var start = 0;
    for (var i = 1; i <= sorted.length; i++) {
      if (i < sorted.length && sorted[i].date == sorted[start].date) continue;
      final day = sorted.sublist(start, i);
      groups.add(
        DayGroup(
          date: day.first.date,
          transactions: day,
          net: Money.sum(day.map(_signed)),
        ),
      );
      start = i;
    }
    return groups;
  }

  static int _newestFirst(Transaction a, Transaction b) {
    final byDate = b.date.compareTo(a.date);
    if (byDate != 0) return byDate;
    final byCreated = b.createdAt.compareTo(a.createdAt);
    if (byCreated != 0) return byCreated;
    return b.id.compareTo(a.id);
  }

  static Money _signed(Transaction t) => switch (t.kind) {
    EntryKind.income => t.amount,
    EntryKind.expense => -t.amount,
  };

  @override
  bool operator ==(Object other) =>
      other is DayGroup &&
      other.date == date &&
      other.net == net &&
      _sameList(other.transactions, transactions);

  @override
  int get hashCode => Object.hash(date, net, Object.hashAll(transactions));

  @override
  String toString() =>
      'DayGroup($date, ${transactions.length} transactions, net ${net.pesos})';

  static bool _sameList(List<Transaction> a, List<Transaction> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
