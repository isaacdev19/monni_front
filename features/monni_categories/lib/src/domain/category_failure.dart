/// Why a category operation was rejected.
sealed class CategoryFailure implements Exception {
  const CategoryFailure();
}

/// Why a name is not valid.
enum CategoryNameProblem {
  /// Nothing left after trimming.
  empty,

  /// Longer than `CategoryName.maxLength`.
  tooLong,
}

/// The name breaks the naming rules.
final class CategoryNameInvalid extends CategoryFailure {
  /// Creates the failure for [problem].
  const CategoryNameInvalid(this.problem);

  /// What is wrong with the name.
  final CategoryNameProblem problem;

  @override
  String toString() => 'CategoryNameInvalid(${problem.name})';
}

/// Another category of the same kind already has that name.
final class CategoryNameTaken extends CategoryFailure {
  /// Creates the failure for [name].
  const CategoryNameTaken(this.name);

  /// The name that is taken.
  final String name;

  @override
  String toString() => 'CategoryNameTaken($name)';
}

/// No category has that id, or it was deleted.
final class CategoryNotFound extends CategoryFailure {
  /// Creates the failure for [id].
  const CategoryNotFound(this.id);

  /// The id that was not found.
  final String id;

  @override
  String toString() => 'CategoryNotFound($id)';
}

/// A reorder list is not exactly the active categories of that kind.
final class CategoryOrderMismatch extends CategoryFailure {
  /// Creates the failure.
  const CategoryOrderMismatch();

  @override
  String toString() => 'CategoryOrderMismatch()';
}
