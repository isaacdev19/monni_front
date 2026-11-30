import 'package:core/core.dart';
import 'package:monni_transactions/monni_transactions.dart';

/// A transaction for pure tests.
Transaction transaction({
  EntryKind kind = EntryKind.expense,
  int pesos = 1000,
  bool deleted = false,
}) => Transaction(
  id: 'id-$pesos-${kind.name}',
  kind: kind,
  amount: Money(pesos),
  categoryId: 'category',
  date: LocalDate(2026, 11, 30),
  note: null,
  isFixed: false,
  recurringItemId: null,
  createdAt: DateTime.utc(2026, 11, 30),
  updatedAt: DateTime.utc(2026, 11, 30),
  deletedAt: deleted ? DateTime.utc(2026, 11, 30) : null,
);
