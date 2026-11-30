import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/src/domain/transaction_failure.dart';
import 'package:monni_transactions/src/domain/transaction_input.dart';
import 'package:monni_transactions/src/domain/transaction_repository.dart';
import 'package:monni_transactions/src/ui/new_transaction/amount_input_formatter.dart';
import 'package:monni_transactions/src/ui/new_transaction/category_sheet.dart';
import 'package:monni_transactions/src/ui/new_transaction/date_label.dart';
import 'package:monni_transactions/src/ui/new_transaction/new_transaction_form.dart';

/// «Registrar»: registers an expense or an income (Figma frame 11:268).
///
/// It talks to the repositories it receives, never to the database, and
/// calls [onSaved] after a successful save; `app` decides where to go.
class NewTransactionScreen extends StatefulWidget {
  /// Creates the screen.
  const NewTransactionScreen({
    required this.transactions,
    required this.categories,
    required this.onSaved,
    this.today,
    super.key,
  });

  /// Saves the transaction.
  final TransactionRepository transactions;

  /// Lists the categories to pick from (never archived ones).
  final CategoryRepository categories;

  /// Called once the transaction is saved.
  final VoidCallback onSaved;

  /// Today's date; defaults to the device's day. For tests.
  final LocalDate Function()? today;

  @override
  State<NewTransactionScreen> createState() => _NewTransactionScreenState();
}

class _NewTransactionScreenState extends State<NewTransactionScreen> {
  late LocalDate _today = _readToday();
  late NewTransactionForm _form = NewTransactionForm.initial(_today);
  late Stream<List<Category>> _categories = _watchCategories();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _note = TextEditingController();
  bool _saving = false;

  LocalDate _readToday() => (widget.today ?? LocalDate.today)();

  Stream<List<Category>> _watchCategories() =>
      widget.categories.watchCategories(_form.kind);

  @override
  void initState() {
    super.initState();
    _amount.addListener(() {
      final amount = AmountInputFormatter.amountOf(_amount.text);
      if (amount != _form.amount) {
        setState(() => _form = _form.withAmount(amount));
      }
    });
    _note.addListener(() => _form = _form.withNote(_note.text));
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _setKind(EntryKind kind) {
    if (kind == _form.kind) return;
    setState(() {
      _form = _form.withKind(kind);
      _categories = _watchCategories();
    });
  }

  Future<void> _pickDate() async {
    _today = _readToday();
    final date = _form.date;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(date.year, date.month, date.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(_today.year, _today.month, _today.day),
    );
    if (picked == null || !mounted) return;
    setState(() => _form = _form.withDate(LocalDate.fromDateTime(picked)));
  }

  Future<void> _seeMore(List<Category> all) async {
    final picked = await showCategorySheet(
      context,
      title: context.l10n.transactionsNewAllCategories,
      categories: all,
      selectedId: _form.categoryId,
    );
    if (picked == null || !mounted) return;
    setState(() => _form = _form.withCategory(picked.id));
  }

  Future<void> _save(TransactionInput input) async {
    if (_saving) return;
    setState(() => _saving = true);
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    String? error;
    var categoryGone = false;
    try {
      await widget.transactions.create(input);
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
      setState(() => _saving = false);
      widget.onSaved();
      return;
    }
    setState(() {
      _saving = false;
      if (categoryGone) {
        // Archived or deleted meanwhile: drop it and reload the list.
        _form = _form.withCategory(null);
        _categories = _watchCategories();
      }
    });
    error ??= l10n.transactionsNewCategoryUnavailable;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = MonniColors.of(context);
    return Scaffold(
      backgroundColor: colors.bg.app,
      body: SafeArea(
        child: StreamBuilder<List<Category>>(
          stream: _categories,
          builder: (context, snapshot) {
            final all = snapshot.data;
            // A category archived elsewhere drops out of the list: forget it.
            final selectedId =
                all != null && all.any((c) => c.id == _form.categoryId)
                ? _form.categoryId
                : null;
            final form = _form.withCategory(selectedId);
            return ListView(
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
              children: [
                _Header(
                  subtitle: l10n.transactionsNewSubtitle,
                  title: l10n.transactionsNewTitle,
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
                  onChanged: (index) => _setKind(
                    index == 0 ? EntryKind.expense : EntryKind.income,
                  ),
                ),
                MonniAmountInput(
                  label: l10n.transactionsNewAmountLabel,
                  currencySymbol: l10n.transactionsNewCurrencySymbol,
                  controller: _amount,
                  inputFormatters: const [AmountInputFormatter()],
                ),
                _CategorySection(
                  label: l10n.transactionsNewCategoryLabel,
                  seeMore: l10n.transactionsNewSeeMore,
                  empty: form.kind == EntryKind.expense
                      ? l10n.transactionsNewNoCategoriesExpense
                      : l10n.transactionsNewNoCategoriesIncome,
                  categories: all,
                  selectedId: selectedId,
                  onSelected: (id) =>
                      setState(() => _form = _form.withCategory(id)),
                  onSeeMore: all == null || all.isEmpty
                      ? null
                      : () => _seeMore(all),
                ),
                const SizedBox(height: 22),
                MonniFormCard(
                  rows: [
                    if (form.kind == EntryKind.expense)
                      MonniFormRow(
                        glyph: MonniIconGlyph.receipt,
                        label: l10n.transactionsNewFixedLabel,
                        value: form.isFixed
                            ? l10n.transactionsNewFixedOn
                            : l10n.transactionsNewFixedOff,
                        trailing: MonniSwitch(
                          value: form.isFixed,
                          semanticLabel: l10n.transactionsNewFixedLabel,
                          onChanged: (value) => setState(
                            () => _form = _form.withFixed(value: value),
                          ),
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
                  label: l10n.transactionsNewSave,
                  isLoading: _saving,
                  onPressed: form.canSave && !_saving
                      // Read the form at tap time: the note does not rebuild.
                      ? () => unawaited(
                          _save(_form.withCategory(selectedId).toInput()),
                        )
                      : null,
                ),
              ],
            );
          },
        ),
      ),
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
