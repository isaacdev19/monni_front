import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/src/domain/transaction_failure.dart';
import 'package:monni_transactions/src/domain/transaction_input.dart';
import 'package:monni_transactions/src/domain/transaction_repository.dart';
import 'package:monni_transactions/src/ui/amount_input_formatter.dart';
import 'package:monni_transactions/src/ui/transaction_form/date_label.dart';
import 'package:monni_transactions/src/ui/transaction_form/transaction_form.dart';

/// «Registrar» (Figma 11:268) and, with a [transactionId], «Editar»
/// (Figma 53:1660): registers an expense or an income, or changes, deletes
/// or undoes a saved one.
///
/// It talks to the repositories it receives, never to the database, and
/// calls [onDone] after a save, a delete or an undone payment; `app`
/// decides where to go. A delete or an undone payment leaves a snackbar
/// with «Deshacer» that brings the transaction back.
class TransactionFormScreen extends StatefulWidget {
  /// Creates the screen.
  const TransactionFormScreen({
    required this.transactions,
    required this.categories,
    required this.onDone,
    this.transactionId,
    this.undoPayment,
    this.today,
    super.key,
  });

  /// Saves, deletes and restores the transaction.
  final TransactionRepository transactions;

  /// Lists the categories to pick from (never archived ones, except the
  /// one the edited transaction already has).
  final CategoryRepository categories;

  /// Called once the transaction is saved, deleted or its payment undone.
  final VoidCallback onDone;

  /// The transaction to edit; null registers a new one.
  final String? transactionId;

  /// Takes back the payment of the recurring item `itemId` in `month`
  /// («Deshacer pago»). `app` passes the recurring feature's use case.
  /// Without it, a payment offers no «Deshacer pago».
  final Future<void> Function({
    required String itemId,
    required YearMonth month,
  })?
  undoPayment;

  /// Today's date; defaults to the device's day. For tests.
  final LocalDate Function()? today;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  late LocalDate _today = _readToday();

  /// Null while the edited transaction loads.
  late TransactionForm? _form = widget.transactionId == null
      ? TransactionForm.initial(_today)
      : null;

  /// The edited transaction's category, kept in the list if archived.
  Category? _kept;
  Stream<List<Category>>? _categories;
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _note = TextEditingController();
  String _amountText = '';

  /// Whether the user changed the amount: only then can it show an error.
  bool _amountTouched = false;
  bool _busy = false;

  LocalDate _readToday() => (widget.today ?? LocalDate.today)();

  Stream<List<Category>> _watchCategories(EntryKind kind) => widget.categories
      .watchCategories(kind)
      .map((offered) => withKeptCategory(offered, _kept));

  @override
  void initState() {
    super.initState();
    _amount.addListener(_amountChanged);
    _note.addListener(() => _form = _form?.withNote(_note.text));
    final id = widget.transactionId;
    if (id == null) {
      _categories = _watchCategories(_form!.kind);
    } else {
      unawaited(_load(id));
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _amountChanged() {
    final form = _form;
    // The cursor moving also notifies: only a new text counts.
    if (form == null || _amount.text == _amountText) return;
    _amountText = _amount.text;
    setState(() {
      _amountTouched = true;
      _form = form.withAmount(AmountInputFormatter.amountOf(_amount.text));
    });
  }

  Future<void> _load(String id) async {
    final transaction = await widget.transactions.findById(id);
    if (!mounted) return;
    if (transaction == null || transaction.isDeleted) {
      _leave(context.l10n.transactionsEditNotFound);
      return;
    }
    final category = await widget.categories.findById(transaction.categoryId);
    if (!mounted) return;
    final form = TransactionForm.fromTransaction(transaction);
    _amountText =
        AmountInputFormatter.formatText(
          '${transaction.amount.pesos}',
          keepZero: true,
        ) ??
        '';
    _amount.text = _amountText;
    _note.text = form.note;
    setState(() {
      _kept = category;
      _form = form;
      _categories = _watchCategories(form.kind);
    });
  }

  /// Goes back with [message] in a snackbar.
  void _leave(String message) {
    MonniSnackBar.show(ScaffoldMessenger.of(context), message: message);
    widget.onDone();
  }

  void _setKind(EntryKind kind) {
    final form = _form!;
    if (kind == form.kind) return;
    setState(() {
      _form = form.withKind(kind);
      _categories = _watchCategories(kind);
    });
  }

  Future<void> _pickDate() async {
    _today = _readToday();
    final form = _form!;
    final range = form.dateRange(_today);
    DateTime at(LocalDate day) => DateTime(day.year, day.month, day.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: at(form.pickerInitialDate(_today)),
      firstDate: at(range.first),
      lastDate: at(range.last),
    );
    if (picked == null || !mounted) return;
    setState(() => _form = _form!.withDate(LocalDate.fromDateTime(picked)));
  }

  Future<void> _seeMore(List<Category> all) async {
    final picked = await showCategorySheet(
      context,
      title: context.l10n.transactionsNewAllCategories,
      categories: all,
      selectedId: _form!.categoryId,
    );
    if (picked == null || !mounted) return;
    setState(() => _form = _form!.withCategory(picked.id));
  }

  Future<void> _save(TransactionInput input) async {
    if (_busy) return;
    setState(() => _busy = true);
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final id = widget.transactionId;
    String? error;
    var categoryGone = false;
    try {
      if (id == null) {
        await widget.transactions.create(input);
      } else {
        await widget.transactions.update(id, input);
      }
    } on TransactionNotFound {
      if (mounted) _leave(l10n.transactionsEditNotFound);
      return;
    } on TransactionCategoryNotFound {
      categoryGone = true;
    } on TransactionCategoryArchived {
      categoryGone = true;
    } on TransactionCategoryKindMismatch {
      categoryGone = true;
    } on Object {
      error = l10n.transactionsNewSaveError;
    }
    if (!mounted) return;
    if (!categoryGone && error == null) {
      setState(() => _busy = false);
      widget.onDone();
      return;
    }
    setState(() {
      _busy = false;
      if (categoryGone) {
        // Archived or deleted meanwhile: drop it and reload the list.
        _form = _form!.withCategory(null);
        _categories = _watchCategories(_form!.kind);
      }
    });
    error ??= l10n.transactionsNewCategoryUnavailable;
    MonniSnackBar.show(messenger, message: error);
  }

  Future<void> _delete(String id) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await MonniConfirmDialog.show(
      context,
      title: l10n.transactionsEditDeleteTitle,
      message: l10n.transactionsEditDeleteMessage,
      confirmLabel: l10n.transactionsEditDeleteConfirm,
      cancelLabel: l10n.transactionsEditDeleteCancel,
    );
    if (!confirmed || !mounted) return;
    await _takeBack(
      () => widget.transactions.delete(id),
      id: id,
      done: l10n.transactionsEditDeleted,
      messenger: messenger,
    );
  }

  Future<void> _undoPayment(
    Future<void> Function({required String itemId, required YearMonth month})
    undo, {
    required String id,
    required String itemId,
  }) => _takeBack(
    // The month the payment is saved in: the form keeps it.
    () => undo(itemId: itemId, month: _form!.date.yearMonth),
    id: id,
    done: context.l10n.transactionsEditPaymentUndone,
    messenger: ScaffoldMessenger.of(context),
  );

  /// Runs [remove] (a soft delete of [id]), goes back and offers to bring
  /// it back from a snackbar that says [done].
  Future<void> _takeBack(
    Future<void> Function() remove, {
    required String id,
    required String done,
    required ScaffoldMessengerState messenger,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    final l10n = context.l10n;
    try {
      await remove();
    } on TransactionNotFound {
      if (mounted) _leave(l10n.transactionsEditNotFound);
      return;
    } on Object {
      if (!mounted) return;
      setState(() => _busy = false);
      MonniSnackBar.show(messenger, message: l10n.transactionsEditDeleteError);
      return;
    }
    // The snackbar outlives this screen: it holds what it needs.
    final transactions = widget.transactions;
    final restoreError = l10n.transactionsEditRestoreError;
    MonniSnackBar.show(
      messenger,
      message: done,
      actionLabel: l10n.transactionsEditUndo,
      onAction: () => unawaited(
        _restore(transactions, id, messenger: messenger, error: restoreError),
      ),
    );
    if (mounted) widget.onDone();
  }

  static Future<void> _restore(
    TransactionRepository transactions,
    String id, {
    required ScaffoldMessengerState messenger,
    required String error,
  }) async {
    try {
      await transactions.restore(id);
    } on Object {
      MonniSnackBar.show(messenger, message: error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final form = _form;
    final categories = _categories;
    return Scaffold(
      backgroundColor: colors.bg.app,
      body: SafeArea(
        child: form == null || categories == null
            ? const SizedBox.expand()
            : StreamBuilder<List<Category>>(
                stream: categories,
                builder: (context, snapshot) =>
                    _buildForm(context, form, snapshot.data),
              ),
      ),
    );
  }

  Widget _buildForm(
    BuildContext context,
    TransactionForm current,
    List<Category>? all,
  ) {
    final l10n = context.l10n;
    final colors = MonniColors.of(context);
    final id = widget.transactionId;
    // A category archived elsewhere drops out of the list: forget it.
    final selectedId = all != null && all.any((c) => c.id == current.categoryId)
        ? current.categoryId
        : null;
    final form = current.withCategory(selectedId);
    final itemId = form.recurringItemId;
    final undo = widget.undoPayment;
    final amountInvalid = !(form.amount?.isPositive ?? false);
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
      children: [
        _Header(
          subtitle: id == null
              ? l10n.transactionsNewSubtitle
              : l10n.transactionsEditSubtitle,
          title: id == null
              ? l10n.transactionsNewTitle
              : l10n.transactionsEditTitle,
        ),
        if (itemId != null)
          MonniNotice(
            title: l10n.transactionsEditPaymentTitle,
            description: l10n.transactionsEditPaymentDescription,
          ),
        MonniSegmentedControl(
          segments: [
            MonniSegment(
              label: l10n.transactionsNewKindExpense,
              glyph: MonniIconGlyph.arrowUp,
              tone: MonniSegmentTone.expense,
            ),
            MonniSegment(
              label: l10n.transactionsNewKindIncome,
              glyph: MonniIconGlyph.arrowDown,
              tone: MonniSegmentTone.income,
            ),
          ],
          selectedIndex: form.kind == EntryKind.expense ? 0 : 1,
          // The kind of a saved transaction never changes.
          onChanged: form.isEditing
              ? null
              : (index) =>
                    _setKind(index == 0 ? EntryKind.expense : EntryKind.income),
        ),
        MonniAmountInput(
          label: l10n.transactionsNewAmountLabel,
          currencySymbol: l10n.transactionsNewCurrencySymbol,
          controller: _amount,
          inputFormatters: const [AmountInputFormatter(keepZero: true)],
          errorText: _amountTouched && amountInvalid
              ? l10n.transactionsFormAmountError
              : null,
        ),
        _CategorySection(
          label: l10n.transactionsNewCategoryLabel,
          seeMore: l10n.transactionsNewSeeMore,
          empty: form.kind == EntryKind.expense
              ? l10n.transactionsNewNoCategoriesExpense
              : l10n.transactionsNewNoCategoriesIncome,
          categories: all,
          selectedId: selectedId,
          onSelected: (id) => setState(() => _form = _form!.withCategory(id)),
          onSeeMore: all == null || all.isEmpty ? null : () => _seeMore(all),
        ),
        const SizedBox(height: 22),
        MonniFormCard(
          rows: [
            // A recurring payment is always fixed: no switch.
            if (form.kind == EntryKind.expense && itemId == null)
              MonniFormRow(
                glyph: MonniIconGlyph.receipt,
                label: l10n.transactionsNewFixedLabel,
                value: form.isFixed
                    ? l10n.transactionsNewFixedOn
                    : l10n.transactionsNewFixedOff,
                trailing: MonniSwitch(
                  value: form.isFixed,
                  semanticLabel: l10n.transactionsNewFixedLabel,
                  onChanged: (value) =>
                      setState(() => _form = _form!.withFixed(value: value)),
                ),
              ),
            MonniFormRow(
              glyph: MonniIconGlyph.calendar,
              label: l10n.transactionsNewDateLabel,
              value: dateLabel(form.date, _today, l10n),
              trailing: MonniIcon(
                MonniIconGlyph.chevron,
                size: 17,
                color: colors.text.icon,
              ),
              onTap: _pickDate,
            ),
            MonniNoteField(
              label: l10n.transactionsNewNoteLabel,
              placeholder: l10n.transactionsNewNoteHint,
              controller: _note,
              maxLength: TransactionRules.maxNoteLength,
            ),
          ],
        ),
        const SizedBox(height: 19),
        MonniPrimaryButton(
          label: id == null
              ? l10n.transactionsNewSave
              : l10n.transactionsEditSave,
          isLoading: _busy,
          onPressed: form.canSave && !_busy
              // Read the form at tap time: the note does not rebuild.
              ? () =>
                    unawaited(_save(_form!.withCategory(selectedId).toInput()))
              : null,
        ),
        if (id != null && itemId == null)
          MonniTextAction(
            label: l10n.transactionsEditDelete,
            tone: MonniTextActionTone.danger,
            onPressed: _busy ? null : () => unawaited(_delete(id)),
          ),
        if (id != null && itemId != null && undo != null)
          MonniTextAction(
            label: l10n.transactionsEditUndoPayment,
            tone: MonniTextActionTone.danger,
            onPressed: _busy
                ? null
                : () => unawaited(_undoPayment(undo, id: id, itemId: itemId)),
          ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.subtitle, required this.title});

  final String subtitle;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            subtitle,
            style: MonniTypography.bodyMd.copyWith(
              color: colors.text.secondary,
            ),
          ),
          const SizedBox(height: 4),
          Semantics(
            header: true,
            child: Text(
              title,
              style: MonniTypography.headingPage.copyWith(
                color: colors.text.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.label,
    required this.seeMore,
    required this.empty,
    required this.categories,
    required this.selectedId,
    required this.onSelected,
    required this.onSeeMore,
  });

  final String label;
  final String seeMore;
  final String empty;
  final List<Category>? categories;
  final String? selectedId;
  final ValueChanged<String> onSelected;
  final VoidCallback? onSeeMore;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final all = categories;
    final visible = all == null
        ? const <Category>[]
        : visibleCategories(all, selectedId);
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: MonniTypography.labelMd.copyWith(
                    color: colors.text.secondary,
                  ),
                ),
              ),
              if (onSeeMore != null)
                Semantics(
                  button: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onSeeMore,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        seeMore,
                        style: MonniTypography.linkMd.copyWith(
                          color: colors.brand.green,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 11),
          if (all == null)
            const SizedBox(height: 84)
          else if (all.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                empty,
                style: MonniTypography.captionMd.copyWith(
                  color: colors.text.secondary,
                ),
              ),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (index, category) in visible.indexed) ...[
                  if (index > 0) const SizedBox(width: 8),
                  Expanded(
                    child: MonniCategoryOption(
                      label: category.name,
                      glyph: category.icon.glyph,
                      tone: category.icon.tone,
                      selected: category.id == selectedId,
                      onTap: () => onSelected(category.id),
                    ),
                  ),
                ],
                // Keep tiles at a quarter width when there are fewer than 4.
                for (
                  var i = visibleCategories(all, selectedId).length;
                  i < 4;
                  i++
                ) ...[
                  const SizedBox(width: 8),
                  const Expanded(child: SizedBox()),
                ],
              ],
            ),
        ],
      ),
    );
  }
}
