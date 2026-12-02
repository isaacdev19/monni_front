import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_budget/src/domain/budget_failure.dart';
import 'package:monni_budget/src/domain/budget_repository.dart';
import 'package:monni_budget/src/ui/budget_edit/limits_form.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/monni_transactions.dart'
    show AmountInputFormatter;

/// «Editar topes»: the limit of every active expense category for the
/// current month (Figma 47:1292 and 47:1396). An empty field means no
/// limit. «Guardar topes» saves everything in one transaction.
///
/// It talks to the repositories it receives and calls [onDone] to leave;
/// `app` decides where that goes.
class BudgetEditScreen extends StatefulWidget {
  /// Creates the screen.
  const BudgetEditScreen({
    required this.budgets,
    required this.categories,
    required this.onDone,
    this.today,
    super.key,
  });

  /// Reads and saves the month's limits.
  final BudgetRepository budgets;

  /// The active expense categories, in their order.
  final CategoryRepository categories;

  /// Called to leave: after saving, or after cancelling.
  final VoidCallback onDone;

  /// Today's date; defaults to the device's day. For tests.
  final LocalDate Function()? today;

  @override
  State<BudgetEditScreen> createState() => _BudgetEditScreenState();
}

class _BudgetEditScreenState extends State<BudgetEditScreen> {
  static const AmountInputFormatter _formatter = AmountInputFormatter(
    keepZero: true,
  );

  late final YearMonth _month = (widget.today ?? LocalDate.today)().yearMonth;
  List<Category>? _categories;
  LimitsForm? _form;
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, FocusNode> _focusNodes = {};
  bool _failed = false;
  bool _saving = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  /// A snapshot of the categories and limits: it does not change while the
  /// user edits.
  Future<void> _load() async {
    try {
      final (categories, limits) = await (
        widget.categories.watchCategories(EntryKind.expense).first,
        widget.budgets.watchMonth(_month).first,
      ).wait;
      if (!mounted) return;
      final form = LimitsForm.start(
        [for (final category in categories) category.id],
        {for (final limit in limits) limit.categoryId: limit.limit},
      );
      for (final controller in _controllers.values) {
        controller.dispose();
      }
      for (final node in _focusNodes.values) {
        node.dispose();
      }
      _controllers.clear();
      _focusNodes.clear();
      for (final category in categories) {
        final controller = TextEditingController(
          text: form.textOf(category.id),
        );
        controller.addListener(() => _onTyped(category.id, controller.text));
        _controllers[category.id] = controller;
        _focusNodes[category.id] = FocusNode();
      }
      setState(() {
        _categories = categories;
        _form = form;
        _failed = false;
      });
    } on Object {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _onTyped(String categoryId, String text) {
    final form = _form;
    if (form == null || form.textOf(categoryId) == text) return;
    setState(() => _form = form.withText(categoryId, text));
  }

  bool get _hasChanges => _form?.hasChanges ?? false;

  /// «Cancelar» or the system back: asks first when something changed.
  Future<void> _cancel() async {
    if (_hasChanges) {
      final l10n = context.l10n;
      final discard = await MonniConfirmSheet.show(
        context,
        title: l10n.budgetEditDiscardTitle,
        confirmLabel: l10n.budgetEditDiscardAction,
        cancelLabel: l10n.budgetEditKeepEditing,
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
    if (form == null || !form.canSave || _saving) return;
    final l10n = context.l10n;
    if (form.clearsEverything) {
      final clear = await MonniConfirmSheet.show(
        context,
        title: l10n.budgetEditClearTitle(DateTime(_month.year, _month.month)),
        message: l10n.budgetEditClearMessage,
        confirmLabel: l10n.budgetEditClearAction,
        cancelLabel: l10n.budgetEditKeepEditing,
      );
      if (!clear || !mounted) return;
    }
    setState(() => _saving = true);
    try {
      await widget.budgets.saveLimits(_month, form.changes);
      if (!mounted) return;
      _leave();
    } on BudgetFailure catch (failure) {
      if (!mounted) return;
      setState(() => _saving = false);
      final archived =
          failure is BudgetCategoryArchived ||
          failure is BudgetCategoryNotFound;
      _showMessage(
        archived
            ? l10n.budgetEditCategoryUnavailable
            : l10n.budgetEditSaveError,
      );
      // A category went away while editing: show the list as it is now.
      if (archived) unawaited(_load());
    } on Object {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(l10n.budgetEditSaveError);
    }
  }

  void _showMessage(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final form = _form;
    final month = l10n.budgetMonthOverline(DateTime(_month.year, _month.month));
    return PopScope(
      canPop: _leaving || !_hasChanges,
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
                      overline: _capitalized(month),
                      title: l10n.budgetEditTitle,
                      trailingActionLabel: l10n.budgetEditCancel,
                      onTrailingAction: _cancel,
                    ),
                    ..._body(context, l10n, form),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                child: MonniPrimaryButton(
                  label: l10n.budgetEditSave,
                  isLoading: _saving,
                  onPressed: form != null && form.canSave ? _save : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _body(
    BuildContext context,
    AppLocalizations l10n,
    LimitsForm? form,
  ) {
    final colors = MonniColors.of(context);
    if (_failed) {
      return [
        Text(
          l10n.budgetEditLoadError,
          textAlign: TextAlign.center,
          style: MonniTypography.bodyLg.copyWith(color: colors.text.secondary),
        ),
      ];
    }
    final categories = _categories;
    if (form == null || categories == null) return const [];
    return [
      MonniListCard(
        showDividers: false,
        inset: MonniListCardInset.form,
        rows: [
          for (final (index, category) in categories.indexed)
            MonniLimitRow(
              name: category.name,
              glyph: category.icon.glyph,
              tone: category.icon.tone,
              controller: _controllers[category.id]!,
              focusNode: _focusNodes[category.id]!,
              prefix: l10n.budgetEditCurrency,
              placeholder: l10n.budgetEditPlaceholder,
              inputFormatters: const [_formatter],
              errorText: form.hasError(category.id)
                  ? l10n.budgetEditErrorZero
                  : null,
              showDivider: index < categories.length - 1,
            ),
        ],
      ),
      const SizedBox(height: 16),
      MonniTotalRow(
        label: l10n.budgetEditTotalLabel,
        value: const MoneyFormat().format(form.total),
      ),
      const SizedBox(height: 16),
      Text(
        l10n.budgetEditHelp,
        style: MonniTypography.captionSm.copyWith(color: colors.text.secondary),
      ),
    ];
  }

  /// «noviembre 2026» → «Noviembre 2026».
  static String _capitalized(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}
