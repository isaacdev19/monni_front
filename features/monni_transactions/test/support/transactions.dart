import 'package:core/core.dart';
import 'package:monni_transactions/monni_transactions.dart';

/// A transaction for pure tests.
Transaction transaction({
  EntryKind kind = EntryKind.expense,
  int pesos = 1000,
  bool deleted = false,
  String? id,
  LocalDate? date,
  DateTime? createdAt,
  String? note,
}) {
  final created = createdAt ?? DateTime.utc(2026, 11, 30);
  return Transaction(
    id: id ?? 'id-$pesos-${kind.name}',
    kind: kind,
    amount: Money(pesos),
    categoryId: 'category',
    date: date ?? LocalDate(2026, 11, 30),
    note: note,
    isFixed: false,
    recurringItemId: null,
    createdAt: created,
    updatedAt: created,
    deletedAt: deleted ? created : null,
  );
}
