import 'package:app/src/categories/categories_providers.dart';
import 'package:app/src/clock/clock_providers.dart';
import 'package:app/src/database/database_provider.dart';
import 'package:app/src/transactions/transactions_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monni_recurring/monni_recurring.dart';

/// The fixed expense templates. Typed as [RecurringRepository] so readers
/// depend on the interface only.
final Provider<RecurringRepository> recurringRepositoryProvider =
    Provider<RecurringRepository>(
      (ref) => DriftRecurringRepository(
        ref.watch(databaseProvider),
        categories: ref.watch(categoryRepositoryProvider),
        now: ref.watch(nowProvider),
      ),
    );

/// Payments of fixed expenses, kept as transactions through the
/// transactions feature's public repository.
final Provider<RecurringPayments> recurringPaymentsProvider =
    Provider<RecurringPayments>(
      (ref) => TransactionRecurringPayments(
        ref.watch(transactionRepositoryProvider),
      ),
    );

/// The Gastos fijos list of a month.
final Provider<WatchRecurringMonth> watchRecurringMonthProvider =
    Provider<WatchRecurringMonth>(
      (ref) => WatchRecurringMonth(
        items: ref.watch(recurringRepositoryProvider),
        payments: ref.watch(recurringPaymentsProvider),
      ),
    );

/// «Marcar pagado».
final Provider<MarkRecurringPaid> markRecurringPaidProvider =
    Provider<MarkRecurringPaid>(
      (ref) => MarkRecurringPaid(ref.watch(recurringPaymentsProvider)),
    );

/// «Deshacer».
final Provider<UndoRecurringPayment> undoRecurringPaymentProvider =
    Provider<UndoRecurringPayment>(
      (ref) => UndoRecurringPayment(ref.watch(recurringPaymentsProvider)),
    );
