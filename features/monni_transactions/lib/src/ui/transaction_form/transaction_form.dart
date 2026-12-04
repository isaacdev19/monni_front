import 'package:core/core.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/src/domain/transaction.dart';
import 'package:monni_transactions/src/domain/transaction_input.dart';

/// What the user entered on the register or edit screen. Immutable.
final class TransactionForm {
  /// Creates the form with every field.
  const TransactionForm({
    required this.kind,
    required this.amount,
    required this.categoryId,
    required this.date,
    required this.note,
    required this.isFixed,
    this.isEditing = false,
    this.recurringItemId,
  });

  /// The saved [transaction], to edit it: its kind is locked and, if it
  /// pays a recurring item, its month too.
  factory TransactionForm.fromTransaction(Transaction transaction) =>
      TransactionForm(
        kind: transaction.kind,
        amount: transaction.amount,
        categoryId: transaction.categoryId,
        date: transaction.date,
        note: transaction.note ?? '',
        isFixed: transaction.isFixed,
        isEditing: true,
        recurringItemId: transaction.recurringItemId,
      );

  /// Earliest day the date picker offers to a plain transaction.
  static final LocalDate earliestDate = LocalDate(2000, 1, 1);

  /// An empty expense dated [today].
  factory TransactionForm.initial(LocalDate today) => TransactionForm(
    kind: EntryKind.expense,
    amount: null,
    categoryId: null,
    date: today,
    note: '',
    isFixed: false,
  );

  /// Expense or income.
  final EntryKind kind;

  /// Amount typed so far; null while empty.
  final Money? amount;

  /// Chosen category; null until the user picks one.
  final String? categoryId;

  /// Day of the transaction.
  final LocalDate date;

  /// Note as typed; the repository trims it.
  final String note;

  /// Fixed expense. Always false for incomes.
  final bool isFixed;

  /// Whether it edits a saved transaction: the kind does not change.
  final bool isEditing;

  /// Recurring item a saved payment pays. Kept as is when saving.
  final String? recurringItemId;

  /// Whether it is the payment of a recurring item: it stays fixed and in
  /// its month.
  bool get isRecurringPayment => recurringItemId != null;

  /// The days the date picker offers, seen on [today]: up to today, and
  /// for a recurring payment only within its month. Never empty: when
  /// today is before that month (a clock moved back), only the first day
  /// of the month remains.
  ({LocalDate first, LocalDate last}) dateRange(LocalDate today) {
    if (!isRecurringPayment) {
      return (
        first: earliestDate,
        last: today.isBefore(earliestDate) ? earliestDate : today,
      );
    }
    final month = date.yearMonth;
    final first = month.firstDay;
    final last = today.isBefore(month.lastDay) ? today : month.lastDay;
    return (first: first, last: last.isBefore(first) ? first : last);
  }

  /// [date] moved into [dateRange], for the picker's first day.
  LocalDate pickerInitialDate(LocalDate today) {
    final range = dateRange(today);
    if (date.isBefore(range.first)) return range.first;
    if (date.isAfter(range.last)) return range.last;
    return date;
  }

  /// Whether the save button is enabled: an amount above zero and a
  /// category.
  bool get canSave => (amount?.isPositive ?? false) && categoryId != null;

  /// Changes the kind. A different kind drops the category (it belongs to
  /// the other kind) and the fixed flag. Ignored while [isEditing].
  TransactionForm withKind(EntryKind value) => value == kind || isEditing
      ? this
      : TransactionForm(
          kind: value,
          amount: amount,
          categoryId: null,
          date: date,
          note: note,
          isFixed: false,
        );

  /// Changes the amount.
  TransactionForm withAmount(Money? value) => _copy(amount: () => value);

  /// Chooses a category, or clears it with null.
  TransactionForm withCategory(String? id) => _copy(categoryId: () => id);

  /// Changes the day. A recurring payment keeps its month: a day of
  /// another month is ignored.
  TransactionForm withDate(LocalDate value) =>
      isRecurringPayment && value.yearMonth != date.yearMonth
      ? this
      : _copy(date: value);

  /// Changes the note.
  TransactionForm withNote(String value) => _copy(note: value);

  /// Marks it as fixed. Ignored for incomes and for recurring payments,
  /// which are always fixed.
  TransactionForm withFixed({required bool value}) => isRecurringPayment
      ? this
      : _copy(isFixed: kind == EntryKind.expense && value);

  /// The repository input. Only valid when [canSave] is true.
  TransactionInput toInput() {
    assert(canSave, 'toInput needs an amount and a category.');
    return TransactionInput(
      kind: kind,
      amount: amount!,
      categoryId: categoryId!,
      date: date,
      note: note,
      isFixed: kind == EntryKind.expense && isFixed,
      recurringItemId: recurringItemId,
    );
  }

  TransactionForm _copy({
    Money? Function()? amount,
    String? Function()? categoryId,
    LocalDate? date,
    String? note,
    bool? isFixed,
  }) => TransactionForm(
    kind: kind,
    amount: amount == null ? this.amount : amount(),
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    date: date ?? this.date,
    note: note ?? this.note,
    isFixed: isFixed ?? this.isFixed,
    isEditing: isEditing,
    recurringItemId: recurringItemId,
  );
}

/// The categories shown as tiles: the first [count], with [selectedId]
/// taking the last place if it is further down the list.
List<Category> visibleCategories(
  List<Category> all,
  String? selectedId, {
  int count = 4,
}) {
  final first = all.take(count).toList();
  if (selectedId == null || first.any((c) => c.id == selectedId)) {
    return first;
  }
  final selected = all.where((c) => c.id == selectedId);
  if (selected.isEmpty) return first;
  return [...all.take(count - 1), selected.first];
}

/// The categories [offered] for new transactions, plus [kept] at the end
/// when it is not among them: the archived category of a saved
/// transaction stays selectable while editing it.
List<Category> withKeptCategory(List<Category> offered, Category? kept) {
  if (kept == null || offered.any((c) => c.id == kept.id)) return offered;
  return [...offered, kept];
}
