import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_recurring/src/domain/mark_recurring_paid.dart';
import 'package:monni_recurring/src/domain/recurring_item.dart';
import 'package:monni_transactions/monni_transactions.dart';

/// «Confirmar pago» (Figma 12:549 and 12:608): pays a fixed expense in a
/// month, with its usual amount or one adjusted for that month only.
///
/// The item's usual amount never changes. Closing it any other way than
/// «Confirmar pago» pays nothing. Open it with [show].
class RecurringPaySheet extends StatefulWidget {
  /// Creates the sheet.
  const RecurringPaySheet({
    required this.item,
    required this.month,
    required this.today,
    required this.markPaid,
    super.key,
  });

  /// Opens the sheet over everything and answers whether [item] was paid.
  static Future<bool> show(
    BuildContext context, {
    required RecurringItem item,
    required YearMonth month,
    required LocalDate Function() today,
    required MarkRecurringPaid markPaid,
  }) async {
    final paid = await showModalBottomSheet<bool>(
      context: context,
      // Above the app shell, so the bottom nav does not cover the sheet.
      useRootNavigator: true,
      // Lets it rise with the keyboard.
      isScrollControlled: true,
      // A drag would close it even while saving; the x, a tap outside and
      // back do the same, and wait for the save.
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) => RecurringPaySheet(
        item: item,
        month: month,
        today: today,
        markPaid: markPaid,
      ),
    );
    return paid ?? false;
  }

  /// The fixed expense to pay.
  final RecurringItem item;

  /// The month it is paid in.
  final YearMonth month;

  /// Today's date, read when the payment is confirmed.
  final LocalDate Function() today;

  /// Records the payment.
  final MarkRecurringPaid markPaid;

  @override
  State<RecurringPaySheet> createState() => _RecurringPaySheetState();
}

class _RecurringPaySheetState extends State<RecurringPaySheet> {
  static const MoneyFormat _money = MoneyFormat();

  final TextEditingController _amount = TextEditingController();
  final FocusNode _focus = FocusNode();

  /// «¿El valor cambió este mes?».
  bool _changed = false;

  /// Whether the user touched the amount: until then it shows no error.
  bool _edited = false;

  bool _saving = false;
  bool _saveFailed = false;

  @override
  void initState() {
    super.initState();
    _amount.addListener(_onAmountChanged);
  }

  @override
  void dispose() {
    _amount
      ..removeListener(_onAmountChanged)
      ..dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onAmountChanged() {
    if (!_changed) return;
    setState(() {
      _edited = true;
      _saveFailed = false;
    });
  }

  /// The adjusted amount, or null while it is empty.
  Money? get _typed => AmountInputFormatter.amountOf(_amount.text);

  /// Whether the adjusted amount can be paid.
  bool get _amountValid => _typed?.isPositive ?? false;

  /// On: the field starts with the usual amount, focused. Off: whatever
  /// was typed is dropped.
  void _toggle(bool changed) {
    setState(() {
      _changed = changed;
      _saveFailed = false;
      _amount.removeListener(_onAmountChanged);
      if (changed) {
        final text =
            AmountInputFormatter.formatText('${widget.item.amount.pesos}') ??
            '';
        _amount.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      } else {
        _amount.clear();
      }
      _amount.addListener(_onAmountChanged);
      _edited = false;
    });
  }

  Future<void> _confirm() async {
    if (_saving) return;
    final adjusted = _changed ? _typed : null;
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    final navigator = Navigator.of(context);
    try {
      await widget.markPaid(
        item: widget.item,
        month: widget.month,
        today: widget.today(),
        paidAmount: adjusted,
      );
      if (mounted) navigator.pop(true);
    } on Object {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveFailed = true;
        });
      }
    }
  }

  void _close() {
    if (_saving) return;
    unawaited(Navigator.of(context).maybePop(false));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final item = widget.item;
    final usual = _money.format(item.amount);
    final showError = _changed && _edited && !_amountValid;
    final canConfirm = !_saving && (!_changed || _amountValid);
    return PopScope(
      // Waits for the save: the user must know whether it was paid.
      canPop: !_saving,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: MonniConfirmPaymentSheet(
          overline: l10n.recurringPayOverline,
          title: item.name,
          usualLabel: l10n.recurringPayUsualLabel,
          usualAmount: usual,
          changedLabel: l10n.recurringPayChangedLabel,
          changedHelp: l10n.recurringPayChangedHelp(
            DateTime(widget.month.year, widget.month.month),
          ),
          changed: _changed,
          onChangedToggle: _toggle,
          amountField: MonniAmountBox(
            label: l10n.recurringPayAmountLabel,
            currencySymbol: l10n.recurringPayCurrency,
            controller: _amount,
            focusNode: _focus,
            autofocus: true,
            inputFormatters: const [AmountInputFormatter(keepZero: true)],
            helper: l10n.recurringPayUsualKept(usual),
            errorText: showError ? l10n.recurringPayErrorZero : null,
          ),
          confirmLabel: l10n.recurringPayConfirm,
          onConfirm: canConfirm ? () => unawaited(_confirm()) : null,
          isSaving: _saving,
          errorText: _saveFailed ? l10n.recurringMarkPaidError : null,
          closeLabel: l10n.recurringPayClose,
          onClose: _close,
        ),
      ),
    );
  }
}
