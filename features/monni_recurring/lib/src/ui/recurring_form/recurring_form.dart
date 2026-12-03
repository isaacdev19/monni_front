import 'package:core/core.dart';
import 'package:monni_recurring/src/domain/recurring_item.dart';
import 'package:monni_recurring/src/domain/recurring_repository.dart';
import 'package:monni_recurring/src/domain/recurring_rules.dart';
import 'package:monni_transactions/monni_transactions.dart'
    show AmountInputFormatter;

/// A field of the fixed expense form (Figma 51:1356 and 51:1466).
enum RecurringField {
  /// «Nombre».
  name,

  /// «Monto».
  amount,

  /// «Categoría».
  category,

  /// «Día del mes».
  day,

  /// «Desde».
  start,

  /// «Hasta».
  end,

  /// «Activo», only when editing.
  active,
}

/// What the fixed expense form holds: the text of each field, the chosen
/// category and months, and whether the item is active.
///
/// Pure Dart, so the rules of the screen are tested apart. The domain
/// rules come from [RecurringRules]; the form adds the required fields
/// and when each error shows: a field shows its error once it was
/// touched (typed in, or left), so a new form opens clean.
final class RecurringForm {
  const RecurringForm._({
    required this.nameText,
    required this.amountText,
    required this.categoryId,
    required this.dayText,
    required this.startMonth,
    required this.endMonth,
    required this.isActive,
    required this._initial,
    required this._touched,
  });

  /// A new, empty item: «Desde» is the month of [today] and there is no
  /// «Hasta».
  factory RecurringForm.create(LocalDate today) {
    final values = _Values(
      nameText: '',
      amountText: '',
      categoryId: null,
      dayText: '',
      startMonth: today.yearMonth,
      endMonth: null,
      isActive: true,
    );
    return RecurringForm._fromValues(values, initial: values, touched: {});
  }

  /// The saved [item], every field filled («1.250.000» for the amount).
  factory RecurringForm.edit(RecurringItem item) {
    final values = _Values(
      nameText: item.name,
      amountText: _format.formatNumber(item.amount),
      categoryId: item.categoryId,
      dayText: '${item.dayOfMonth}',
      startMonth: item.startMonth,
      endMonth: item.endMonth,
      isActive: item.isActive,
    );
    return RecurringForm._fromValues(values, initial: values, touched: {});
  }

  factory RecurringForm._fromValues(
    _Values values, {
    required _Values initial,
    required Set<RecurringField> touched,
  }) => RecurringForm._(
    nameText: values.nameText,
    amountText: values.amountText,
    categoryId: values.categoryId,
    dayText: values.dayText,
    startMonth: values.startMonth,
    endMonth: values.endMonth,
    isActive: values.isActive,
    initial: initial,
    touched: Set.unmodifiable(touched),
  );

  static const MoneyFormat _format = MoneyFormat();

  /// Text of «Nombre» as typed.
  final String nameText;

  /// Text of «Monto», e.g. «1.250.000».
  final String amountText;

  /// The chosen category; null until one is picked.
  final String? categoryId;

  /// Text of «Día del mes», e.g. «31».
  final String dayText;

  /// «Desde».
  final YearMonth startMonth;

  /// «Hasta»; null is «Sin fecha de fin».
  final YearMonth? endMonth;

  /// «Activo».
  final bool isActive;

  final _Values _initial;
  final Set<RecurringField> _touched;

  _Values get _values => _Values(
    nameText: nameText,
    amountText: amountText,
    categoryId: categoryId,
    dayText: dayText,
    startMonth: startMonth,
    endMonth: endMonth,
    isActive: isActive,
  );

  RecurringForm _with(_Values values, {RecurringField? touch}) =>
      RecurringForm._fromValues(
        values,
        initial: _initial,
        touched: {..._touched, ?touch},
      );

  /// The form with «Nombre» set to [text]; the field counts as touched.
  RecurringForm withName(String text) =>
      _with(_values.copy(nameText: text), touch: RecurringField.name);

  /// The form with «Monto» set to [text]; the field counts as touched.
  RecurringForm withAmount(String text) =>
      _with(_values.copy(amountText: text), touch: RecurringField.amount);

  /// The form with the category [id]; null takes it away (e.g. it was
  /// archived meanwhile).
  RecurringForm withCategory(String? id) =>
      _with(_values.copy(categoryId: () => id), touch: RecurringField.category);

  /// The form with «Día del mes» set to [text]; the field counts as
  /// touched.
  RecurringForm withDay(String text) =>
      _with(_values.copy(dayText: text), touch: RecurringField.day);

  /// The form with «Desde» set to [month].
  RecurringForm withStart(YearMonth month) =>
      _with(_values.copy(startMonth: month), touch: RecurringField.start);

  /// The form with «Hasta» set to [month]; null is «Sin fecha de fin».
  RecurringForm withEnd(YearMonth? month) =>
      _with(_values.copy(endMonth: () => month), touch: RecurringField.end);

  /// The form with «Activo» set to [active].
  RecurringForm withActive({required bool active}) =>
      _with(_values.copy(isActive: active), touch: RecurringField.active);

  /// The form with [field] touched, e.g. when the user leaves it empty.
  RecurringForm touch(RecurringField field) => _with(_values, touch: field);

  /// Whether [field] was typed in or left.
  bool isTouched(RecurringField field) => _touched.contains(field);

  /// The amount typed; null when empty or zero.
  Money? get amount => AmountInputFormatter.amountOf(amountText);

  /// The day typed; null when empty.
  int? get day => int.tryParse(dayText);

  /// Every domain rule the fields break, whether touched or not. An empty
  /// amount or day breaks its rule like a zero does.
  Set<RecurringProblem> get problems => RecurringRules.check(
    name: nameText,
    amount: amount ?? Money.zero,
    dayOfMonth: day ?? 0,
    startMonth: startMonth,
    endMonth: endMonth,
  );

  /// What [field] shows under its row now: its problem once touched, or
  /// null. «Hasta» before «Desde» shows at once: only picking a month gets
  /// there.
  RecurringProblem? errorOf(RecurringField field) {
    final problems = this.problems;
    RecurringProblem? first(List<RecurringProblem> candidates) {
      for (final problem in candidates) {
        if (problems.contains(problem)) return problem;
      }
      return null;
    }

    return switch (field) {
      RecurringField.end => first([RecurringProblem.endBeforeStart]),
      _ when !isTouched(field) => null,
      RecurringField.name => first([
        RecurringProblem.nameEmpty,
        RecurringProblem.nameTooLong,
      ]),
      RecurringField.amount => first([
        RecurringProblem.amountNotPositive,
        RecurringProblem.amountTooLarge,
      ]),
      RecurringField.day => first([RecurringProblem.dayOutOfRange]),
      RecurringField.category ||
      RecurringField.start ||
      RecurringField.active => null,
    };
  }

  /// Whether the save button is on: no rule broken and a category chosen.
  bool get canSave => problems.isEmpty && categoryId != null;

  /// Whether anything differs from how the form opened.
  bool get hasChanges => _values != _initial;

  /// Whether «Activo» differs from how the form opened.
  bool get activeChanged => isActive != _initial.isActive;

  /// What to save. Only when [canSave].
  RecurringItemInput toInput() {
    if (!canSave) throw StateError('The form cannot be saved: $problems');
    return RecurringItemInput(
      name: nameText,
      amount: amount!,
      categoryId: categoryId!,
      dayOfMonth: day!,
      startMonth: startMonth,
      endMonth: endMonth,
    );
  }
}

/// The plain values of the form, compared to know whether it changed.
final class _Values {
  const _Values({
    required this.nameText,
    required this.amountText,
    required this.categoryId,
    required this.dayText,
    required this.startMonth,
    required this.endMonth,
    required this.isActive,
  });

  final String nameText;
  final String amountText;
  final String? categoryId;
  final String dayText;
  final YearMonth startMonth;
  final YearMonth? endMonth;
  final bool isActive;

  _Values copy({
    String? nameText,
    String? amountText,
    String? Function()? categoryId,
    String? dayText,
    YearMonth? startMonth,
    YearMonth? Function()? endMonth,
    bool? isActive,
  }) => _Values(
    nameText: nameText ?? this.nameText,
    amountText: amountText ?? this.amountText,
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    dayText: dayText ?? this.dayText,
    startMonth: startMonth ?? this.startMonth,
    endMonth: endMonth == null ? this.endMonth : endMonth(),
    isActive: isActive ?? this.isActive,
  );

  @override
  bool operator ==(Object other) =>
      other is _Values &&
      other.nameText == nameText &&
      other.amountText == amountText &&
      other.categoryId == categoryId &&
      other.dayText == dayText &&
      other.startMonth == startMonth &&
      other.endMonth == endMonth &&
      other.isActive == isActive;

  @override
  int get hashCode => Object.hash(
    nameText,
    amountText,
    categoryId,
    dayText,
    startMonth,
    endMonth,
    isActive,
  );
}
