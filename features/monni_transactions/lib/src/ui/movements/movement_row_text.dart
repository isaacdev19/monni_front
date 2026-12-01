import 'package:core/core.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/src/domain/transaction.dart';

/// Title and subtitle of a movement row.
///
/// With a note: the note, then the category name. Without one: the
/// category name, then «Gasto» or «Ingreso». A category that can't be found
/// reads «Sin categoría».
({String title, String subtitle}) movementRowText(
  Transaction transaction,
  Category? category,
  AppLocalizations l10n,
) {
  final categoryName = category?.name ?? l10n.transactionsUncategorized;
  final note = transaction.note;
  if (note != null && note.trim().isNotEmpty) {
    return (title: note, subtitle: categoryName);
  }
  return (
    title: categoryName,
    subtitle: switch (transaction.kind) {
      EntryKind.expense => l10n.transactionsRowExpense,
      EntryKind.income => l10n.transactionsRowIncome,
    },
  );
}
