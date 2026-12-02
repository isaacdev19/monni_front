import 'package:monni_recurring/src/domain/recurring_rules.dart';

/// Why a recurring item operation was rejected.
sealed class RecurringFailure implements Exception {
  const RecurringFailure();
}

/// The item breaks one or more rules; see [RecurringRules.check].
final class RecurringItemInvalid extends RecurringFailure {
  /// Creates the failure with every [problems] found.
  RecurringItemInvalid(Set<RecurringProblem> problems)
    : assert(problems.isNotEmpty, 'An invalid item has a problem.'),
      problems = Set.unmodifiable(problems);

  /// Everything that is wrong, all at once.
  final Set<RecurringProblem> problems;

  @override
  String toString() =>
      'RecurringItemInvalid(${problems.map((p) => p.name).join(', ')})';
}

/// The item does not exist or was deleted.
final class RecurringItemNotFound extends RecurringFailure {
  /// Creates the failure for [id].
  const RecurringItemNotFound(this.id);

  /// The item that was not found.
  final String id;

  @override
  String toString() => 'RecurringItemNotFound($id)';
}
