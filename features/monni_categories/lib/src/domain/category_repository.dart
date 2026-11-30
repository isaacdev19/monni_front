import 'package:core/core.dart';
import 'package:monni_categories/src/domain/category.dart';
import 'package:monni_categories/src/domain/category_failure.dart';
import 'package:monni_categories/src/domain/category_icon.dart';
import 'package:monni_categories/src/domain/category_name.dart';

/// What [CategoryRepository.delete] did.
enum CategoryDeletion {
  /// Nothing used the category: it was soft deleted.
  deleted,

  /// Transactions, recurring items or budgets use it: it was archived
  /// instead, so they keep showing it.
  archived,
}

/// Reads and writes categories. Screens use it, never the database.
///
/// Writes throw a [CategoryFailure] when a rule rejects them.
abstract interface class CategoryRepository {
  /// Categories of [kind] that are not deleted, by sort order and then name.
  ///
  /// Archived ones are left out unless [includeArchived] is true: they are
  /// not offered for new transactions.
  Stream<List<Category>> watchCategories(
    EntryKind kind, {
    bool includeArchived = false,
  });

  /// The category [id], even if archived or deleted, so old transactions
  /// can show it. Null when it never existed.
  Future<Category?> findById(String id);

  /// Creates a category at the end of its kind's order.
  ///
  /// Throws [CategoryNameInvalid] or [CategoryNameTaken] (see
  /// [CategoryName]).
  Future<Category> create({
    required String name,
    required EntryKind kind,
    required CategoryIcon icon,
  });

  /// Renames the category [id] or changes its icon. The kind never changes.
  ///
  /// Throws [CategoryNotFound], [CategoryNameInvalid] or [CategoryNameTaken].
  Future<Category> update(String id, {String? name, CategoryIcon? icon});

  /// Hides the category [id] from new transactions. Throws
  /// [CategoryNotFound].
  Future<void> archive(String id);

  /// Offers the archived category [id] again, in its old position. Throws
  /// [CategoryNotFound].
  Future<void> restore(String id);

  /// Deletes the category [id] if nothing uses it; otherwise archives it.
  /// Throws [CategoryNotFound].
  Future<CategoryDeletion> delete(String id);

  /// Sets the order of the active categories of [kind] to [orderedIds].
  ///
  /// Throws [CategoryOrderMismatch] unless [orderedIds] holds exactly those
  /// categories. Archived ones keep their order.
  Future<void> reorder(EntryKind kind, List<String> orderedIds);
}
