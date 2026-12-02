import 'package:core/core.dart';
import 'package:drift/drift.dart';
import 'package:infrastructure/infrastructure.dart';
import 'package:monni_budget/src/domain/budget_copy_result.dart';
import 'package:monni_budget/src/domain/budget_failure.dart';
import 'package:monni_budget/src/domain/budget_limit.dart';
import 'package:monni_budget/src/domain/budget_repository.dart';
import 'package:monni_categories/monni_categories.dart';

/// [BudgetRepository] on the app's Drift database.
///
/// Categories are checked through the categories feature's public
/// [CategoryRepository]. Every write refreshes `updatedAt`. The table's
/// partial unique index keeps one live limit per month and category, so it
/// is the last guard against duplicates.
final class DriftBudgetRepository implements BudgetRepository {
  /// Creates the repository on `db`. `now` is the clock, for tests.
  DriftBudgetRepository(
    this._db, {
    required this._categories,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final MonniDatabase _db;
  final CategoryRepository _categories;
  final DateTime Function() _now;

  $BudgetsTable get _budgets => _db.budgets;

  @override
  Stream<List<BudgetLimit>> watchMonth(YearMonth month) {
    final query = _db.select(_budgets)
      ..where((b) => b.month.equals(month.toString()) & b.deletedAt.isNull())
      ..orderBy([
        (b) => OrderingTerm.asc(b.createdAt),
        (b) => OrderingTerm.asc(b.id),
      ]);
    return query.watch().map((rows) => rows.map(_toLimit).toList());
  }

  @override
  Future<BudgetLimit> setLimit(
    YearMonth month,
    String categoryId,
    Money limit,
  ) async {
    BudgetRules.checkLimit(limit);
    return _db.transaction(() async {
      await _checkCategory(categoryId);
      return _toLimit(await _upsert(month, categoryId, limit));
    });
  }

  @override
  Future<void> removeLimit(YearMonth month, String categoryId) =>
      _db.transaction(() => _remove(month, categoryId));

  @override
  Future<void> saveLimits(YearMonth month, Map<String, Money?> limits) async {
    // Every amount is checked before anything is written.
    for (final limit in limits.values) {
      if (limit != null) BudgetRules.checkLimit(limit);
    }
    await _db.transaction(() async {
      for (final MapEntry(key: categoryId, value: limit) in limits.entries) {
        if (limit == null) {
          await _remove(month, categoryId);
        } else {
          await _checkCategory(categoryId);
          await _upsert(month, categoryId, limit);
        }
      }
    });
  }

  @override
  Future<BudgetCopyResult> copyPreviousIfEmpty(YearMonth month) =>
      _db.transaction(() async {
        final target = month.toString();
        // Any row, deleted ones too: a month emptied on purpose stays so.
        final anyRow =
            await (_db.selectOnly(_budgets)
                  ..addColumns([_budgets.id])
                  ..where(_budgets.month.equals(target))
                  ..limit(1))
                .getSingleOrNull();
        if (anyRow != null) return const BudgetAlreadySet();

        // The latest earlier month with live limits. "YYYY-MM" sorts like
        // the calendar, so 2026-12 comes right before 2027-01.
        final latest = _budgets.month.max();
        final source =
            (await (_db.selectOnly(_budgets)
                      ..addColumns([latest])
                      ..where(
                        _budgets.deletedAt.isNull() &
                            _budgets.month.isSmallerThanValue(target),
                      ))
                    .getSingle())
                .read(latest);
        if (source == null) return const NoBudgetToCopy();

        final rows =
            await (_db.select(_budgets)
                  ..where((b) => b.month.equals(source) & b.deletedAt.isNull())
                  ..orderBy([(b) => OrderingTerm.asc(b.createdAt)]))
                .get();
        var copied = 0;
        for (final row in rows) {
          // Archived or deleted categories are not carried into a new month.
          final category = await _categories.findById(row.categoryId);
          if (category == null ||
              category.isDeleted ||
              category.isArchived ||
              category.kind != EntryKind.expense) {
            continue;
          }
          await _insert(month, row.categoryId, Money(row.limitAmount));
          copied++;
        }
        if (copied == 0) return const NoBudgetToCopy();
        return BudgetCopied(from: YearMonth.parse(source), count: copied);
      });

  /// Updates the live limit of [categoryId] in [month], or inserts one.
  Future<BudgetRow> _upsert(
    YearMonth month,
    String categoryId,
    Money limit,
  ) async {
    final live = await _liveRow(month, categoryId);
    if (live == null) return _insert(month, categoryId, limit);
    return (await (_db.update(
          _budgets,
        )..where((b) => b.id.equals(live.id))).writeReturning(
          BudgetsCompanion(
            limitAmount: Value(limit.pesos),
            updatedAt: Value(_now().toUtc()),
          ),
        ))
        .single;
  }

  Future<BudgetRow> _insert(YearMonth month, String categoryId, Money limit) {
    final now = _now().toUtc();
    return _db
        .into(_budgets)
        .insertReturning(
          BudgetsCompanion.insert(
            month: month.toString(),
            categoryId: categoryId,
            limitAmount: limit.pesos,
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  Future<void> _remove(YearMonth month, String categoryId) async {
    final now = _now().toUtc();
    await (_db.update(_budgets)..where(
          (b) =>
              b.month.equals(month.toString()) &
              b.categoryId.equals(categoryId) &
              b.deletedAt.isNull(),
        ))
        .write(BudgetsCompanion(deletedAt: Value(now), updatedAt: Value(now)));
  }

  Future<BudgetRow?> _liveRow(YearMonth month, String categoryId) =>
      (_db.select(_budgets)..where(
            (b) =>
                b.month.equals(month.toString()) &
                b.categoryId.equals(categoryId) &
                b.deletedAt.isNull(),
          ))
          .getSingleOrNull();

  Future<void> _checkCategory(String categoryId) async {
    final category = await _categories.findById(categoryId);
    if (category == null || category.isDeleted) {
      throw BudgetCategoryNotFound(categoryId);
    }
    if (category.kind != EntryKind.expense) {
      throw BudgetCategoryNotExpense(categoryId);
    }
    if (category.isArchived) throw BudgetCategoryArchived(categoryId);
  }

  BudgetLimit _toLimit(BudgetRow row) => BudgetLimit(
    id: row.id,
    month: YearMonth.parse(row.month),
    categoryId: row.categoryId,
    limit: Money(row.limitAmount),
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}
