import 'package:core/core.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/src/domain/transaction_input.dart';

/// What the user entered on the register screen. Immutable.
final class NewTransactionForm {
  /// Creates the form with every field.
  const NewTransactionForm({
    required this.kind,
    required this.amount,
    required this.categoryId,
    required this.date,
    required this.note,
    required this.isFixed,
  });

  /// An empty expense dated [today].
  factory NewTransactionForm.initial(LocalDate today) => NewTransactionForm(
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

  /// Whether the save button is enabled: an amount above zero and a
  /// category.
  bool get canSave => (amount?.isPositive ?? false) && categoryId != null;

  /// Changes the kind. A different kind drops the category (it belongs to
  /// the other kind) and the fixed flag.
  NewTransactionForm withKind(EntryKind value) => value == kind
      ? this
      : NewTransactionForm(
          kind: value,
          amount: amount,
          categoryId: null,
          date: date,
          note: note,
          isFixed: false,
        );

  /// Changes the amount.
  NewTransactionForm withAmount(Money? value) => _copy(amount: () => value);

  /// Chooses a category, or clears it with null.
  NewTransactionForm withCategory(String? id) => _copy(categoryId: () => id);

  /// Changes the day.
  NewTransactionForm withDate(LocalDate value) => _copy(date: value);

  /// Changes the note.
  NewTransactionForm withNote(String value) => _copy(note: value);

  /// Marks it as fixed. Ignored for incomes.
  NewTransactionForm withFixed({required bool value}) =>
      _copy(isFixed: kind == EntryKind.expense && value);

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
    );
  }

  NewTransactionForm _copy({
    Money? Function()? amount,
    String? Function()? categoryId,
    LocalDate? date,
    String? note,
    bool? isFixed,
  }) => NewTransactionForm(
    kind: kind,
    amount: amount == null ? this.amount : amount(),
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    date: date ?? this.date,
    note: note ?? this.note,
    isFixed: isFixed ?? this.isFixed,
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
