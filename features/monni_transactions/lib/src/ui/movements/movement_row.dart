import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/src/domain/transaction.dart';
import 'package:monni_transactions/src/ui/movements/movement_row_text.dart';

const MoneyFormat _money = MoneyFormat();

/// The row of [transaction], shared by Movimientos and Inicio.
///
/// Title and subtitle come from [movementRowText]. With [day] the subtitle
/// ends with it: «Mercado · Hoy». The amount carries its sign: «+ $» for
/// incomes, «− $» for expenses. A missing [category] shows the receipt.
MonniMovementRow movementRow(
  Transaction transaction,
  Category? category,
  AppLocalizations l10n, {
  required MonniMovementRowSpacing spacing,
  String? day,
}) {
  final text = movementRowText(transaction, category, l10n);
  final icon = category?.icon ?? CategoryIcon.receipt;
  final isIncome = transaction.kind == EntryKind.income;
  return MonniMovementRow(
    title: text.title,
    subtitle: day == null ? text.subtitle : '${text.subtitle} · $day',
    amount: _money.formatSigned(
      isIncome ? transaction.amount : -transaction.amount,
    ),
    glyph: icon.glyph,
    tone: icon.tone,
    amountTone: isIncome ? MonniAmountTone.income : MonniAmountTone.expense,
    spacing: spacing,
  );
}
