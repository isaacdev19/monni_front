/// Public API of the monni_transactions feature.
library;

// DriftTransactionRepository is for `app` only, which builds the
// dependencies. Everyone else uses TransactionRepository.
export 'src/data/drift_transaction_repository.dart';
export 'src/domain/available_change.dart';
export 'src/domain/change_direction.dart';
export 'src/domain/day_group.dart';
export 'src/domain/month_overview.dart';
export 'src/domain/month_summary.dart';
export 'src/domain/transaction.dart';
export 'src/domain/transaction_failure.dart';
export 'src/domain/transaction_filter.dart';
export 'src/domain/transaction_input.dart';
export 'src/domain/transaction_repository.dart';
export 'src/domain/watch_month_overview.dart';
export 'src/ui/amount_input_formatter.dart';
export 'src/ui/movements/latest_movements.dart';
export 'src/ui/new_transaction/new_transaction_screen.dart';
export 'src/ui/transactions_screen.dart';

/// Route of the transactions tab.
const String transactionsRoute = '/transactions';

/// Route of the register-transaction screen.
const String newTransactionRoute = '/transactions/new';
