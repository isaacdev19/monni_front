/// Public API of the monni_budget feature.
library;

// DriftBudgetRepository is for `app` only, which builds the dependencies.
// Everyone else uses BudgetRepository.
export 'src/data/budget_overview_sources.dart';
export 'src/data/drift_budget_repository.dart';
export 'src/domain/budget_copy_result.dart';
export 'src/domain/budget_failure.dart';
export 'src/domain/budget_limit.dart';
export 'src/domain/budget_overview.dart';
export 'src/domain/budget_repository.dart';
export 'src/domain/budget_status.dart';
export 'src/domain/budget_summary.dart';
export 'src/domain/budget_usage.dart';
export 'src/domain/month_pace.dart';
export 'src/domain/prepare_month_budget.dart';
export 'src/domain/watch_budget_overview.dart';
export 'src/ui/budget_edit_screen.dart';
export 'src/ui/budget_routes.dart';
export 'src/ui/budget_screen.dart';
