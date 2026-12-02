/// Public API of the monni_recurring feature.
library;

// DriftRecurringRepository is for `app` only, which builds the dependencies.
// Everyone else uses RecurringRepository.
export 'src/data/drift_recurring_repository.dart';
export 'src/domain/recurring_failure.dart';
export 'src/domain/recurring_item.dart';
export 'src/domain/recurring_month.dart';
export 'src/domain/recurring_occurrence.dart';
export 'src/domain/recurring_repository.dart';
export 'src/domain/recurring_rules.dart';
export 'src/domain/recurring_schedule.dart';
export 'src/domain/recurring_status.dart';
export 'src/ui/recurring_screen.dart';

/// Route of the recurring items tab.
const String recurringRoute = '/recurring';
