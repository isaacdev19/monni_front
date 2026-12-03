import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_recurring/src/domain/recurring_month_list.dart';
import 'package:monni_recurring/src/domain/recurring_occurrence.dart';
import 'package:monni_recurring/src/domain/recurring_status.dart';

const MoneyFormat _money = MoneyFormat();

/// The card of a fixed expense still to pay: its due day and «Marcar
/// pagado» (null while it is being paid).
MonniFixedCard pendingCard(
  RecurringOccurrence occurrence, {
  required Category? category,
  required AppLocalizations l10n,
  required VoidCallback? onMarkPaid,
  VoidCallback? onEdit,
}) {
  final item = occurrence.item;
  final due = _day(occurrence.dueDate);
  final (status, detail, spoken) = switch (occurrence.status) {
    RecurringStatus.overdue => (
      MonniFixedCardStatus.overdue,
      l10n.recurringOverdueOn(due),
      l10n.recurringStatusOverdue,
    ),
    // The detail already says «Vence hoy»: no status word, or it is read
    // twice.
    RecurringStatus.dueToday => (
      MonniFixedCardStatus.dueToday,
      l10n.recurringDueToday,
      null,
    ),
    // A pending list never holds paid items; treat one as pending.
    RecurringStatus.pending || RecurringStatus.paid => (
      MonniFixedCardStatus.pending,
      l10n.recurringDueOn(due),
      l10n.recurringStatusPending,
    ),
  };
  final icon = category?.icon ?? CategoryIcon.receipt;
  return MonniFixedCard(
    key: ValueKey('pending-${item.id}'),
    name: item.name,
    glyph: icon.glyph,
    tone: icon.tone,
    detail: detail,
    amount: _money.format(item.amount),
    status: status,
    markPaidLabel: l10n.recurringMarkPaid,
    paidLabel: l10n.recurringPaidBadge,
    undoLabel: l10n.recurringUndo,
    onMarkPaid: onMarkPaid,
    onTap: onEdit,
    tapSemanticHint: l10n.recurringCardEditHint,
    statusSemanticLabel: spoken,
    markPaidSemanticLabel: l10n.recurringMarkPaidSemantic(item.name),
    undoSemanticLabel: l10n.recurringUndoSemantic(item.name),
  );
}

/// The card of a fixed expense paid this month: when, what was really
/// paid and «Deshacer» (null while it is being undone).
MonniFixedCard paidCard(
  RecurringPaidEntry entry, {
  required Category? category,
  required AppLocalizations l10n,
  required VoidCallback? onUndo,
  VoidCallback? onEdit,
}) {
  final icon = category?.icon ?? CategoryIcon.receipt;
  return MonniFixedCard(
    key: ValueKey('paid-${entry.payment.id}'),
    name: entry.name,
    glyph: icon.glyph,
    tone: icon.tone,
    detail: l10n.recurringPaidOn(_day(entry.payment.date)),
    amount: _money.format(entry.payment.amount),
    status: MonniFixedCardStatus.paid,
    markPaidLabel: l10n.recurringMarkPaid,
    paidLabel: l10n.recurringPaidBadge,
    undoLabel: l10n.recurringUndo,
    onUndo: onUndo,
    onTap: onEdit,
    tapSemanticHint: l10n.recurringCardEditHint,
    statusSemanticLabel: l10n.recurringPaidBadge,
    markPaidSemanticLabel: l10n.recurringMarkPaidSemantic(entry.name),
    undoSemanticLabel: l10n.recurringUndoSemantic(entry.name),
  );
}

DateTime _day(LocalDate date) => DateTime(date.year, date.month, date.day);
