import 'package:core/core.dart';
import 'package:drift/drift.dart';
import 'package:infrastructure/infrastructure.dart';
import 'package:monni_categories/src/domain/category.dart';
import 'package:monni_categories/src/domain/category_failure.dart';
import 'package:monni_categories/src/domain/category_icon.dart';
import 'package:monni_categories/src/domain/category_name.dart';
import 'package:monni_categories/src/domain/category_repository.dart';

/// [CategoryRepository] on the app's Drift database.
///
/// Every write refreshes `updatedAt`. Ids come from the table's default
/// (UUID v7).
final class DriftCategoryRepository implements CategoryRepository {
  /// Creates the repository on `db`. `now` is the clock, for tests.
  DriftCategoryRepository(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final MonniDatabase _db;
  final DateTime Function() _now;

  $CategoriesTable get _categories => _db.categories;

  @override
  Stream<List<Category>> watchCategories(
    EntryKind kind, {
    bool includeArchived = false,
  }) {
    final query = _db.select(_categories)
      ..where(
        (c) =>
            c.kind.equalsValue(kind) &
            c.deletedAt.isNull() &
            (includeArchived ? const Constant(true) : c.isArchived.not()),
      )
      ..orderBy([
        (c) => OrderingTerm(expression: c.sortOrder),
        (c) => OrderingTerm(expression: c.name),
      ]);
    return query.watch().map((rows) => rows.map(_toCategory).toList());
  }

  @override
  Future<Category?> findById(String id) async {
    final row = await (_db.select(
      _categories,
    )..where((c) => c.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toCategory(row);
  }

  @override
  Future<Category> create({
    required String name,
    required EntryKind kind,
    required CategoryIcon icon,
  }) async {
    // Inside an async body, so a bad name fails the Future, not the call.
    final cleanName = CategoryName.parse(name);
    return _db.transaction(() async {
      await _ensureNameFree(kind, cleanName);
      final now = _now().toUtc();
      final row = await _db
          .into(_categories)
          .insertReturning(
            CategoriesCompanion.insert(
              name: cleanName,
              kind: kind,
              icon: icon.name,
              sortOrder: Value(await _nextSortOrder(kind)),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
      return _toCategory(row);
    });
  }

  @override
  Future<Category> update(String id, {String? name, CategoryIcon? icon}) async {
    final cleanName = name == null ? null : CategoryName.parse(name);
    return _db.transaction(() async {
      final current = await _liveRow(id);
      if (cleanName != null) {
        await _ensureNameFree(current.kind, cleanName, exceptId: id);
      }
      await _write(
        id,
        CategoriesCompanion(
          name: cleanName == null ? const Value.absent() : Value(cleanName),
          icon: icon == null ? const Value.absent() : Value(icon.name),
        ),
      );
      return _toCategory(await _liveRow(id));
    });
  }

  @override
  Future<void> archive(String id) =>
      _write(id, const CategoriesCompanion(isArchived: Value(true)));

  @override
  Future<void> restore(String id) =>
      _write(id, const CategoriesCompanion(isArchived: Value(false)));

  @override
  Future<CategoryDeletion> delete(String id) => _db.transaction(() async {
    await _liveRow(id);
    if (await _isInUse(id)) {
      await _write(id, const CategoriesCompanion(isArchived: Value(true)));
      return CategoryDeletion.archived;
    }
    await _write(id, CategoriesCompanion(deletedAt: Value(_now().toUtc())));
    return CategoryDeletion.deleted;
  });

  @override
  Future<void> reorder(EntryKind kind, List<String> orderedIds) =>
      _db.transaction(() async {
        final active =
            await (_db.select(_categories)..where(
                  (c) =>
                      c.kind.equalsValue(kind) &
                      c.deletedAt.isNull() &
                      c.isArchived.not(),
                ))
                .get();
        final currentOrder = {for (final row in active) row.id: row.sortOrder};
        if (orderedIds.length != currentOrder.length ||
            orderedIds.toSet().length != orderedIds.length ||
            !orderedIds.every(currentOrder.containsKey)) {
          throw const CategoryOrderMismatch();
        }
        for (final (index, id) in orderedIds.indexed) {
          if (currentOrder[id] != index) {
            await _write(id, CategoriesCompanion(sortOrder: Value(index)));
          }
        }
      });

  /// Writes [changes] and a fresh `updatedAt` to the live category [id].
  Future<void> _write(String id, CategoriesCompanion changes) async {
    final updated =
        await (_db.update(_categories)
              ..where((c) => c.id.equals(id) & c.deletedAt.isNull()))
            .write(changes.copyWith(updatedAt: Value(_now().toUtc())));
    if (updated == 0) throw CategoryNotFound(id);
  }

  Future<CategoryRow> _liveRow(String id) async {
    final row = await (_db.select(
      _categories,
    )..where((c) => c.id.equals(id) & c.deletedAt.isNull())).getSingleOrNull();
    if (row == null) throw CategoryNotFound(id);
    return row;
  }

  /// Throws [CategoryNameTaken] if another category of [kind] that is not
  /// deleted (archived included) has the same name key.
  Future<void> _ensureNameFree(
    EntryKind kind,
    String name, {
    String? exceptId,
  }) async {
    final rows = await (_db.select(
      _categories,
    )..where((c) => c.kind.equalsValue(kind) & c.deletedAt.isNull())).get();
    final key = CategoryName.key(name);
    final taken = rows.any(
      (row) => row.id != exceptId && CategoryName.key(row.name) == key,
    );
    if (taken) throw CategoryNameTaken(name);
  }

  Future<int> _nextSortOrder(EntryKind kind) async {
    final maxOrder = _categories.sortOrder.max();
    final row =
        await (_db.selectOnly(_categories)
              ..addColumns([maxOrder])
              ..where(
                _categories.kind.equalsValue(kind) &
                    _categories.deletedAt.isNull(),
              ))
            .getSingle();
    final current = row.read(maxOrder);
    return current == null ? 0 : current + 1;
  }

  /// Whether a live transaction, recurring item or budget uses the category.
  Future<bool> _isInUse(String id) async {
    final row = await _db
        .customSelect(
          'SELECT '
          'EXISTS (SELECT 1 FROM transactions '
          'WHERE category_id = ?1 AND deleted_at IS NULL) '
          'OR EXISTS (SELECT 1 FROM recurring_items '
          'WHERE category_id = ?1 AND deleted_at IS NULL) '
          'OR EXISTS (SELECT 1 FROM budgets '
          'WHERE category_id = ?1 AND deleted_at IS NULL) AS in_use',
          variables: [Variable.withString(id)],
          readsFrom: {_db.transactions, _db.recurringItems, _db.budgets},
        )
        .getSingle();
    return row.read<bool>('in_use');
  }

  static Category _toCategory(CategoryRow row) => Category(
    id: row.id,
    name: row.name,
    kind: row.kind,
    icon: CategoryIcon.fromKey(row.icon),
    sortOrder: row.sortOrder,
    isArchived: row.isArchived,
    isDeleted: row.deletedAt != null,
  );
}
