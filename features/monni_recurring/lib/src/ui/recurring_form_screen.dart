import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_recurring/src/domain/recurring_failure.dart';
import 'package:monni_recurring/src/domain/recurring_repository.dart';
import 'package:monni_recurring/src/domain/recurring_rules.dart';
import 'package:monni_recurring/src/ui/recurring_form/recurring_form.dart';
import 'package:monni_recurring/src/ui/recurring_month_sheet.dart';
import 'package:monni_recurring/src/ui/recurring_text.dart';
import 'package:monni_transactions/monni_transactions.dart'
    show AmountInputFormatter;

/// «Nuevo gasto fijo» and «Editar gasto fijo» (Figma 51:1356, 51:1466,
/// errors in 51:1587, delete in 51:1700).
///
/// Without [itemId] it creates a fixed expense; with it, it edits that
/// one: its fields, «Activo» (pause) and «Eliminar gasto fijo». It talks
/// to the repositories it receives and calls [onDone] to leave; `app`
/// decides where that goes.
class RecurringFormScreen extends StatefulWidget {
  /// Creates the screen.
  const RecurringFormScreen({
    required this.recurring,
    required this.categories,
    required this.onDone,
    this.itemId,
    this.today,
    super.key,
  });

  /// Saves, pauses and deletes the fixed expense.
  final RecurringRepository recurring;

  /// The expense categories to pick from, and the names to show.
  final CategoryRepository categories;

  /// Called to leave: after saving or deleting, or after cancelling.
  final VoidCallback onDone;

  /// The fixed expense to edit; null creates a new one.
  final String? itemId;

  /// Today's date; defaults to the device's day. For tests.
  final LocalDate Function()? today;

  @override
  State<RecurringFormScreen> createState() => _RecurringFormScreenState();
}

enum _Load { loading, ready, failed, notFound }

class _RecurringFormScreenState extends State<RecurringFormScreen> {
  static const AmountInputFormatter _amountFormatter = AmountInputFormatter(
    keepZero: true,
  );
  static final List<TextInputFormatter> _nameFormatters = [
    LengthLimitingTextInputFormatter(RecurringRules.maxNameLength),
  ];
  static final List<TextInputFormatter> _dayFormatters = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(2),
  ];

  late final LocalDate _today = (widget.today ?? LocalDate.today)();
  bool get _editing => widget.itemId != null;

  _Load _load = _Load.loading;
  late RecurringForm _form = RecurringForm.create(_today);

  /// Expense categories by id, archived ones included (an item keeps its
  /// archived category), in their order.
  Map<String, Category> _categories = const {};
  StreamSubscription<List<Category>>? _categoriesSubscription;

  final TextEditingController _name = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _day = TextEditingController();
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _amountFocus = FocusNode();
  final FocusNode _dayFocus = FocusNode();

  bool _saving = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _categoriesSubscription = widget.categories
        .watchCategories(EntryKind.expense, includeArchived: true)
        .listen(
          (list) => setState(
            () => _categories = {
              for (final category in list)
                if (!category.isDeleted) category.id: category,
            },
          ),
          onError: (_) {},
        );
    _listen(_name, RecurringField.name, (form, text) => form.withName(text));
    _listen(
      _amount,
      RecurringField.amount,
      (form, text) => form.withAmount(text),
    );
    _listen(_day, RecurringField.day, (form, text) => form.withDay(text));
    _touchOnLeave(_nameFocus, RecurringField.name);
    _touchOnLeave(_amountFocus, RecurringField.amount);
    _touchOnLeave(_dayFocus, RecurringField.day);
    if (_editing) {
      unawaited(_loadItem());
    } else {
      _load = _Load.ready;
    }
  }

  @override
  void dispose() {
    unawaited(_categoriesSubscription?.cancel());
    for (final controller in [_name, _amount, _day]) {
      controller.dispose();
    }
    for (final node in [_nameFocus, _amountFocus, _dayFocus]) {
      node.dispose();
    }
    super.dispose();
  }

  /// Keeps the form in step with what the user types in [controller].
  void _listen(
    TextEditingController controller,
    RecurringField field,
    RecurringForm Function(RecurringForm form, String text) update,
  ) {
    controller.addListener(() {
      final text = controller.text;
      final current = switch (field) {
        RecurringField.name => _form.nameText,
        RecurringField.amount => _form.amountText,
        _ => _form.dayText,
      };
      if (text == current) return;
      setState(() => _form = update(_form, text));
    });
  }

  /// A field left empty shows its error, as one typed in does.
  void _touchOnLeave(FocusNode node, RecurringField field) {
    node.addListener(() {
      if (node.hasFocus || _form.isTouched(field)) return;
      setState(() => _form = _form.touch(field));
    });
  }

  Future<void> _loadItem() async {
    try {
      final item = await widget.recurring.findById(widget.itemId!);
      if (!mounted) return;
      if (item == null) {
        setState(() => _load = _Load.notFound);
        return;
      }
      final form = RecurringForm.edit(item);
      // Set the form first, so the controllers' listeners see no change.
      _form = form;
      _name.text = form.nameText;
      _amount.text = form.amountText;
      _day.text = form.dayText;
      setState(() => _load = _Load.ready);
    } on Object {
      if (mounted) setState(() => _load = _Load.failed);
    }
  }

  Future<void> _pickCategory() async {
    final current = _categories[_form.categoryId];
    final picked = await showCategorySheet(
      context,
      title: context.l10n.recurringFormCategorySheetTitle,
      categories: [
        for (final category in _categories.values)
          if (!category.isArchived) category,
        // An item keeps its archived category; it shows last, marked.
        if (current != null && current.isArchived) current,
      ],
      selectedId: _form.categoryId,
    );
    if (picked == null || !mounted) return;
    setState(() => _form = _form.withCategory(picked.id));
  }

  Future<void> _pickStart() async {
    final choice = await RecurringMonthSheet.show(
      context,
      title: context.l10n.recurringFormStartLabel,
      selected: _form.startMonth,
      today: _today.yearMonth,
    );
    final month = choice?.month;
    if (month == null || !mounted) return;
    setState(() => _form = _form.withStart(month));
  }

  Future<void> _pickEnd() async {
    final l10n = context.l10n;
    final choice = await RecurringMonthSheet.show(
      context,
      title: l10n.recurringFormEndLabel,
      selected: _form.endMonth,
      today: _today.yearMonth,
      earliest: _form.startMonth,
      noneLabel: l10n.recurringFormNoEnd,
    );
    if (choice == null || !mounted) return;
    setState(() => _form = _form.withEnd(choice.month));
  }

  /// «Cancelar» or the system back: asks first when something changed.
  Future<void> _cancel() async {
    if (_saving) return;
    if (_load == _Load.ready && _form.hasChanges) {
      final l10n = context.l10n;
      final discard = await MonniConfirmSheet.show(
        context,
        title: l10n.recurringFormDiscardTitle,
        confirmLabel: l10n.recurringFormDiscardAction,
        cancelLabel: l10n.recurringFormKeepEditing,
      );
      if (!discard || !mounted) return;
    }
    _leave();
  }

  void _leave() {
    setState(() => _leaving = true);
    widget.onDone();
  }

  Future<void> _save() async {
    final form = _form;
    if (!form.canSave || _saving) return;
    final l10n = context.l10n;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final input = form.toInput();
      final id = widget.itemId;
      if (id == null) {
        await widget.recurring.create(input);
      } else {
        await widget.recurring.update(id, input);
        if (form.activeChanged) {
          await (form.isActive
              ? widget.recurring.resume(id)
              : widget.recurring.pause(id));
        }
      }
      if (!mounted) return;
      _leave();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        switch (error) {
          case RecurringCategoryArchived() || RecurringCategoryNotFound():
            // Gone meanwhile: the user picks another one.
            _form = _form.withCategory(null);
          case RecurringItemNotFound():
            _load = _Load.notFound;
          default:
        }
      });
      _showMessage(switch (error) {
        RecurringCategoryArchived() ||
        RecurringCategoryNotFound() => l10n.recurringFormCategoryUnavailable,
        RecurringItemNotFound() => l10n.recurringFormNotFound,
        _ => l10n.recurringFormSaveError,
      });
    }
  }

  Future<void> _delete() async {
    final id = widget.itemId;
    if (id == null || _saving) return;
    final l10n = context.l10n;
    final confirmed = await MonniConfirmDialog.show(
      context,
      title: l10n.recurringDeleteTitle,
      message: l10n.recurringDeleteMessage,
      confirmLabel: l10n.recurringDeleteConfirm,
      cancelLabel: l10n.recurringDeleteCancel,
    );
    if (!confirmed || !mounted) return;
    setState(() => _saving = true);
    try {
      await widget.recurring.delete(id);
      if (!mounted) return;
      _leave();
    } on Object {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(l10n.recurringFormDeleteError);
    }
  }

  void _showMessage(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ready = _load == _Load.ready;
    return PopScope(
      canPop: _leaving || !ready || (!_form.hasChanges && !_saving),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_cancel());
      },
      child: Scaffold(
        // The button rides up with the keyboard.
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 16, 22, 16),
                  children: [
                    MonniPageHeader(
                      overline: l10n.recurringNewOverline,
                      title: _editing
                          ? l10n.recurringEditTitle
                          : l10n.recurringNewTitle,
                      trailingActionLabel: l10n.recurringNewCancel,
                      onTrailingAction: _cancel,
                    ),
                    ..._body(context, l10n),
                  ],
                ),
              ),
              if (ready)
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                  child: MonniPrimaryButton(
                    label: _editing
                        ? l10n.recurringFormSaveEdit
                        : l10n.recurringFormSaveNew,
                    isLoading: _saving,
                    onPressed: _form.canSave ? _save : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, AppLocalizations l10n) {
    final colors = MonniColors.of(context);
    final message = switch (_load) {
      _Load.loading || _Load.ready => null,
      _Load.failed => l10n.recurringFormLoadError,
      _Load.notFound => l10n.recurringFormNotFound,
    };
    if (message != null) {
      return [
        Text(
          message,
          textAlign: TextAlign.center,
          style: MonniTypography.bodyLg.copyWith(color: colors.text.secondary),
        ),
      ];
    }
    // Nothing until the item is read, so an empty form never flashes.
    if (_load == _Load.loading) return const [];
    final form = _form;
    final category = _categories[form.categoryId];
    String month(YearMonth month) =>
        capitalized(l10n.recurringFormMonth(DateTime(month.year, month.month)));
    final end = form.endMonth;
    return [
      MonniFormCard(
        rows: [
          MonniFormInputRow(
            glyph: MonniIconGlyph.receipt,
            label: l10n.recurringFormNameLabel,
            controller: _name,
            focusNode: _nameFocus,
            placeholder: l10n.recurringFormNamePlaceholder,
            errorText: _errorText(l10n, form.errorOf(RecurringField.name)),
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            inputFormatters: _nameFormatters,
            onSubmitted: (_) => _amountFocus.requestFocus(),
          ),
          MonniFormInputRow(
            glyph: MonniIconGlyph.banknote,
            label: l10n.recurringFormAmountLabel,
            controller: _amount,
            focusNode: _amountFocus,
            prefix: l10n.recurringFormCurrency,
            placeholder: l10n.recurringFormAmountPlaceholder,
            errorText: _errorText(l10n, form.errorOf(RecurringField.amount)),
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: const [_amountFormatter],
            onSubmitted: (_) => _dayFocus.requestFocus(),
          ),
          MonniFormRow(
            glyph: MonniIconGlyph.house,
            label: l10n.recurringFormCategoryLabel,
            value: category?.name,
            placeholder: l10n.recurringFormCategoryPlaceholder,
            trailing: MonniFormRow.chevron(),
            onTap: _saving ? null : _pickCategory,
          ),
          MonniFormInputRow(
            glyph: MonniIconGlyph.calendar,
            label: l10n.recurringFormDayLabel,
            controller: _day,
            focusNode: _dayFocus,
            placeholder: l10n.recurringFormDayPlaceholder,
            errorText: _errorText(l10n, form.errorOf(RecurringField.day)),
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: _dayFormatters,
          ),
          MonniFormRow(
            glyph: MonniIconGlyph.calendar,
            label: l10n.recurringFormStartLabel,
            value: month(form.startMonth),
            trailing: MonniFormRow.chevron(),
            onTap: _saving ? null : _pickStart,
          ),
          MonniFormRow(
            glyph: MonniIconGlyph.calendar,
            label: l10n.recurringFormEndLabel,
            value: end == null ? l10n.recurringFormNoEnd : month(end),
            errorText: _errorText(l10n, form.errorOf(RecurringField.end)),
            trailing: MonniFormRow.chevron(),
            onTap: _saving ? null : _pickEnd,
          ),
          if (_editing)
            MonniFormRow(
              glyph: MonniIconGlyph.check,
              label: l10n.recurringFormActiveLabel,
              value: form.isActive
                  ? l10n.recurringFormActiveOn
                  : l10n.recurringFormActiveOff,
              trailing: MonniSwitch(
                value: form.isActive,
                semanticLabel: l10n.recurringFormActiveLabel,
                onChanged: _saving
                    ? null
                    : (active) => setState(
                        () => _form = _form.withActive(active: active),
                      ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 16),
      Text(
        l10n.recurringFormHelp,
        style: MonniTypography.captionSm.copyWith(color: colors.text.secondary),
      ),
      if (_editing) ...[
        const SizedBox(height: 20),
        Center(
          child: MonniTextAction(
            label: l10n.recurringFormDelete,
            tone: MonniTextActionTone.danger,
            onPressed: _saving ? null : _delete,
          ),
        ),
      ],
    ];
  }

  static String? _errorText(AppLocalizations l10n, RecurringProblem? problem) =>
      switch (problem) {
        null => null,
        RecurringProblem.nameEmpty => l10n.recurringFormErrorName,
        // The field stops at the limit, so this cannot be typed.
        RecurringProblem.nameTooLong => null,
        RecurringProblem.amountNotPositive ||
        RecurringProblem.amountTooLarge => l10n.recurringFormErrorAmount,
        RecurringProblem.dayOutOfRange => l10n.recurringFormErrorDay,
        RecurringProblem.endBeforeStart =>
          l10n.recurringFormErrorEndBeforeStart,
      };
}
