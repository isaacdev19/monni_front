/// Public API of the monni_recurring feature.
library;

// DriftRecurringRepository and TransactionRecurringPayments are for `app`
// only, which builds the dependencies. Everyone else uses RecurringRepository,
// RecurringPayments and the use cases.
export 'src/data/drift_recurring_repository.dart';
export 'src/data/transaction_recurring_payments.dart';
export 'src/domain/mark_recurring_paid.dart';
export 'src/domain/recurring_failure.dart';
export 'src/domain/recurring_item.dart';
export 'src/domain/recurring_month.dart';
export 'src/domain/recurring_month_list.dart';
export 'src/domain/recurring_occurrence.dart';
export 'src/domain/recurring_payment_date.dart';
export 'src/domain/recurring_payments.dart';
export 'src/domain/recurring_repository.dart';
export 'src/domain/recurring_rules.dart';
export 'src/domain/recurring_schedule.dart';
export 'src/domain/recurring_status.dart';
export 'src/domain/undo_recurring_payment.dart';
export 'src/domain/watch_recurring_month.dart';
export 'src/ui/recurring_form_screen.dart';
export 'src/ui/recurring_pay_sheet.dart';
export 'src/ui/recurring_routes.dart';
export 'src/ui/recurring_screen.dart';
export 'src/ui/upcoming_recurring.dart';

/// Route of the recurring items tab.
const String recurringRoute = '/recurring';
