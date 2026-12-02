import 'package:core/core.dart';

const MoneyFormat _format = MoneyFormat();

/// What the text of one limit field means.
sealed class LimitDraft {
  const LimitDraft();

  /// Reads the text of a field: empty is «sin tope», 0 or anything that is
  /// not a whole amount is invalid, otherwise the limit in pesos.
  static LimitDraft parse(String text) => switch (_format.parse(text)) {
    MoneyEmpty() => const EmptyDraft(),
    MoneyParsed(:final money) when money.isPositive => AmountDraft(money),
    _ => const InvalidDraft(),
  };

  /// The limit it stands for: null for «sin tope» and for an invalid text.
  Money? get limit => switch (this) {
    AmountDraft(:final amount) => amount,
    _ => null,
  };
}

/// The field is empty: the category has no limit.
final class EmptyDraft extends LimitDraft {
  /// Creates the draft.
  const EmptyDraft();

  @override
  bool operator ==(Object other) => other is EmptyDraft;

  @override
  int get hashCode => (EmptyDraft).hashCode;
}

/// The field holds 0 (or text that is not an amount): «Escribe un monto
/// mayor a 0».
final class InvalidDraft extends LimitDraft {
  /// Creates the draft.
  const InvalidDraft();

  @override
  bool operator ==(Object other) => other is InvalidDraft;

  @override
  int get hashCode => (InvalidDraft).hashCode;
}

/// The field holds a limit greater than zero.
final class AmountDraft extends LimitDraft {
  /// Creates the draft for [amount].
  const AmountDraft(this.amount);

  /// The limit in pesos.
  final Money amount;

  @override
  bool operator ==(Object other) =>
      other is AmountDraft && other.amount == amount;

  @override
  int get hashCode => amount.hashCode;
}

/// The «Editar topes» form: the saved limits and what each field says now.
///
/// Pure Dart, so the rules of the screen are tested apart: the total, the
/// errors, whether there is anything to save, and exactly what changed.
final class LimitsForm {
  const LimitsForm._({
    required this.categoryIds,
    required this._saved,
    required this._texts,
  });

  /// The form for [categoryIds] (in their order), each field starting with
  /// its [saved] limit as «650.000», or empty without one.
  factory LimitsForm.start(
    List<String> categoryIds,
    Map<String, Money> saved,
  ) => LimitsForm._(
    categoryIds: List.unmodifiable(categoryIds),
    saved: Map.unmodifiable({
      for (final id in categoryIds)
        if (saved[id] != null) id: saved[id]!,
    }),
    texts: Map.unmodifiable({
      for (final id in categoryIds)
        id: saved[id] == null ? '' : _format.formatNumber(saved[id]!),
    }),
  );

  /// The categories shown, in order.
  final List<String> categoryIds;

  final Map<String, Money> _saved;
  final Map<String, String> _texts;

  /// The text of the field of [categoryId].
  String textOf(String categoryId) => _texts[categoryId] ?? '';

  /// The form with [text] in the field of [categoryId].
  LimitsForm withText(String categoryId, String text) => LimitsForm._(
    categoryIds: categoryIds,
    saved: _saved,
    texts: Map.unmodifiable({..._texts, categoryId: text}),
  );

  /// What the field of [categoryId] means.
  LimitDraft draftOf(String categoryId) => LimitDraft.parse(textOf(categoryId));

  /// Whether the field of [categoryId] shows «Escribe un monto mayor a 0».
  bool hasError(String categoryId) => draftOf(categoryId) is InvalidDraft;

  /// Whether any field is wrong; saving is off while it is.
  bool get hasErrors => categoryIds.any(hasError);

  /// Sum of the valid limits, updated while typing. Invalid fields count
  /// as nothing.
  Money get total =>
      Money.sum([for (final id in categoryIds) ?draftOf(id).limit]);

  /// Only what changed, ready for `BudgetRepository.saveLimits`: a limit
  /// to set, or null to remove one. Untouched fields are left out.
  Map<String, Money?> get changes => {
    for (final id in categoryIds)
      if (draftOf(id) is! InvalidDraft && draftOf(id).limit != _saved[id])
        id: draftOf(id).limit,
  };

  /// Whether any field differs from what is saved (an invalid field
  /// counts as a change).
  bool get hasChanges => categoryIds.any(hasError) || changes.isNotEmpty;

  /// Whether «Guardar topes» is on.
  bool get canSave => hasChanges && !hasErrors;

  /// Whether saving would leave a month that had limits without any.
  bool get clearsEverything =>
      _saved.isNotEmpty && categoryIds.every((id) => draftOf(id) is EmptyDraft);
}
