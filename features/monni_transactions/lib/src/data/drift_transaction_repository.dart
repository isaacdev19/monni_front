import 'package:core/core.dart';
import 'package:drift/drift.dart';
import 'package:infrastructure/infrastructure.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/src/domain/day_group.dart';
import 'package:monni_transactions/src/domain/month_summary.dart';
import 'package:monni_transactions/src/domain/transaction.dart';
import 'package:monni_transactions/src/domain/transaction_failure.dart';
import 'package:monni_transactions/src/domain/transaction_filter.dart';
import 'package:monni_transactions/src/domain/transaction_input.dart';
import 'package:monni_transactions/src/domain/transaction_repository.dart';

/// [TransactionRepository] on the app's Drift database.
///
/// Categories are checked through the categories feature's public
/// [CategoryRepository]. Every write refreshes `updatedAt`. Ids come from
/// the table's default (UUID v7).
final class DriftTransactionRepository implements TransactionRepository {
  /// Creates the repository on `db`. `now` is the clock, for tests.
  DriftTransactionRepository(
    this._db, {
    required this._categories,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final MonniDatabase _db;
  final CategoryRepository _categories;
  final DateTime Function() _now;

  $TransactionsTable get _transactions => _db.transactions;

  @override
  Stream<List<Transaction>> watchMonth(
    YearMonth month, {
    TransactionFilter filter = TransactionFilter.all,
  }) {
    // Half-open range on the YYYY-MM-DD text: it uses the date index and
    // needs no "last day of the month".
    final from = month.firstDay.toString();
    final until = month.next.firstDay.toString();
    final kind = filter.kind;
    final query = _db.select(_transactions)
      ..where(
        (t) =>
            t.deletedAt.isNull() &
            t.date.isBiggerOrEqualValue(from) &
            t.date.isSmallerThanValue(until) &
            (kind == null ? const Constant(true) : t.kind.equalsValue(kind)),
      )
      ..orderBy([
        (t) => OrderingTerm.desc(t.date),
        (t) => OrderingTerm.desc(t.createdAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    return query.watch().map((rows) => rows.map(_toTransaction).toList());
  }

  @override
  Stream<List<Transaction>> watchLatest({required int limit}) {
    if (limit <= 0) {
      throw ArgumentError.value(limit, 'limit', 'Must be greater than 0.');
    }
    final query = _db.select(_transactions)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([
        (t) => OrderingTerm.desc(t.date),
        (t) => OrderingTerm.desc(t.createdAt),
        (t) => OrderingTerm.desc(t.id),
      ])
      ..limit(limit);
    return query.watch().map((rows) => rows.map(_toTransaction).toList());
  }

  @override
  Stream<List<DayGroup>> watchMonthByDay(
    YearMonth month, {
    TransactionFilter filter = TransactionFilter.all,
  }) => watchMonth(month, filter: filter).map(DayGroup.groupByDay);

  @override
  Stream<MonthSummary> watchMonthSummary(YearMonth month) =>
      watchMonth(month).map(MonthSummary.fromTransactions);

  @override
  Future<Transaction?> findById(String id) async {
    final row = await (_db.select(
      _transactions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toTransaction(row);
  }

  @override
  Future<Transaction> create(TransactionInput input) async {
    TransactionRules.checkAmount(input.amount);
    final note = TransactionRules.cleanNote(input.note);
    return _db.transaction(() async {
      await _checkCategory(input.kind, input.categoryId, allowArchived: false);
      await _checkRecurringItem(input.recurringItemId);
      final now = _now().toUtc();
      final row = await _db
          .into(_transactions)
          .insertReturning(
            TransactionsCompanion.insert(
              kind: input.kind,
              amount: input.amount.pesos,
              categoryId: input.categoryId,
              date: input.date.toString(),
              note: Value(note),
              isFixed: Value(input.isFixed),
              recurringItemId: Value(input.recurringItemId),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
      return _toTransaction(row);
    });
  }

  @override
  Future<Transaction> update(String id, TransactionInput input) async {
    TransactionRules.checkAmount(input.amount);
    final note = TransactionRules.cleanNote(input.note);
    return _db.transaction(() async {
      final current = await _liveRow(id);
      // An old transaction keeps its archived category; switching to an
      // archived one is not allowed.
      await _checkCategory(
        input.kind,
        input.categoryId,
        allowArchived: input.categoryId == current.categoryId,
      );
      await _checkRecurringItem(input.recurringItemId);
      await _write(
        id,
        TransactionsCompanion(
          kind: Value(input.kind),
          amount: Value(input.amount.pesos),
          categoryId: Value(input.categoryId),
          date: Value(input.date.toString()),
          note: Value(note),
          isFixed: Value(input.isFixed),
          recurringItemId: Value(input.recurringItemId),
        ),
      );
      return _toTransaction(await _liveRow(id));
    });
  }

  @override
  Future<void> delete(String id) =>
      _write(id, TransactionsCompanion(deletedAt: Value(_now().toUtc())));

  @override
  Future<void> restore(String id) => _db.transaction(() async {
    final row = await (_db.select(
      _transactions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) throw TransactionNotFound(id);
    if (row.deletedAt == null) return;
    final category = await _categories.findById(row.categoryId);
    if (category == null || category.isDeleted) {
      throw TransactionCategoryNotFound(row.categoryId);
    }
    await (_db.update(_transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        deletedAt: const Value(null),
        updatedAt: Value(_now().toUtc()),
      ),
    );
  });

  /// Writes [changes] and a fresh `updatedAt` to the live transaction [id].
  Future<void> _write(String id, TransactionsCompanion changes) async {
    final updated =
        await (_db.update(_transactions)
              ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
            .write(changes.copyWith(updatedAt: Value(_now().toUtc())));
    if (updated == 0) throw TransactionNotFound(id);
  }

  Future<TransactionRow> _liveRow(String id) async {
    final row = await (_db.select(
      _transactions,
    )..where((t) => t.id.equals(id) & t.deletedAt.isNull())).getSingleOrNull();
    if (row == null) throw TransactionNotFound(id);
    return row;
  }

  Future<void> _checkCategory(
    EntryKind kind,
    String categoryId, {
    required bool allowArchived,
  }) async {
    final category = await _categories.findById(categoryId);
    if (category == null || category.isDeleted) {
      throw TransactionCategoryNotFound(categoryId);
    }
    if (category.kind != kind) {
      throw TransactionCategoryKindMismatch(categoryId);
    }
    if (category.isArchived && !allowArchived) {
      throw TransactionCategoryArchived(categoryId);
    }
  }

  Future<void> _checkRecurringItem(String? recurringItemId) async {
    if (recurringItemId == null) return;
    final row =
        await (_db.select(_db.recurringItems)..where(
              (r) => r.id.equals(recurringItemId) & r.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (row == null) throw TransactionRecurringItemNotFound(recurringItemId);
  }

  static Transaction _toTransaction(TransactionRow row) => Transaction(
    id: row.id,
    kind: row.kind,
    amount: Money(row.amount),
    categoryId: row.categoryId,
    date: LocalDate.parse(row.date),
    note: row.note,
    isFixed: row.isFixed,
    recurringItemId: row.recurringItemId,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
    deletedAt: row.deletedAt,
  );
}
