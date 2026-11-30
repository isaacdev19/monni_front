import 'package:core/core.dart';
import 'package:monni_transactions/src/domain/transaction_failure.dart';

/// The fields a user enters for a transaction, to create or update it.
final class TransactionInput {
  /// Creates the input.
  const TransactionInput({
    required this.kind,
    required this.amount,
    required this.categoryId,
    required this.date,
    this.note,
    this.isFixed = false,
    this.recurringItemId,
  });

  /// Expense or income.
  final EntryKind kind;

  /// Amount; see [TransactionRules.checkAmount].
  final Money amount;

  /// Category of the same kind, not archived for new transactions.
  final String categoryId;

  /// Calendar day of the transaction.
  final LocalDate date;

  /// Optional note; see [TransactionRules.cleanNote].
  final String? note;

  /// Whether it is a fixed expense or income.
  final bool isFixed;

  /// Recurring item it pays, if any.
  final String? recurringItemId;
}

/// Rules that need no data: amount range and note shape.
abstract final class TransactionRules {
  /// Longest note, in characters.
  static const int maxNoteLength = 140;

  /// Throws [TransactionAmountInvalid] unless [amount] is greater than zero
  /// and at most `Money.maxPesos`.
  static void checkAmount(Money amount) {
    if (!amount.isPositive) {
      throw const TransactionAmountInvalid(AmountProblem.tooSmall);
    }
    if (amount.pesos > Money.maxPesos) {
      throw const TransactionAmountInvalid(AmountProblem.tooLarge);
    }
  }

  /// Trims [note]; blank notes become null. Throws
  /// [TransactionNoteTooLong] above [maxNoteLength] characters.
  static String? cleanNote(String? note) {
    final trimmed = note?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.runes.length > maxNoteLength) {
      throw const TransactionNoteTooLong();
    }
    return trimmed;
  }
}
