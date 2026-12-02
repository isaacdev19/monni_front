import 'package:core/core.dart';
import 'package:drift/drift.dart';
import 'package:infrastructure/infrastructure.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_recurring/src/domain/recurring_failure.dart';
import 'package:monni_recurring/src/domain/recurring_item.dart';
import 'package:monni_recurring/src/domain/recurring_repository.dart';
import 'package:monni_recurring/src/domain/recurring_rules.dart';

/// [RecurringRepository] on the app's Drift database.
///
/// The domain rules run before anything is written ([RecurringRules]);
/// categories are checked through the categories feature's public
/// [CategoryRepository]. Every write refreshes `updatedAt`; deleting sets
/// `deletedAt`. The table's CHECKs are the last guard.
final class DriftRecurringRepository implements RecurringRepository {
  /// Creates the repository on `db`. `now` is the clock, for tests.
  DriftRecurringRepository(
    this._db, {
    required this._categories,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final MonniDatabase _db;
  final CategoryRepository _categories;
  final DateTime Function() _now;

  $RecurringItemsTable get _items => _db.recurringItems;

  @override
  Stream<List<RecurringItem>> watchAll() => _watchLive(activeOnly: false);

  @override
  Stream<List<RecurringItem>> watchActive() => _watchLive(activeOnly: true);

  @override
  Stream<List<RecurringItem>> watchForMonth(YearMonth month) =>
      _watchLive(activeOnly: true).map(
        (items) => [
          for (final item in items)
            if (item.appliesTo(month)) item,
        ],
      );

  @override
  Future<RecurringItem?> findById(String id) async {
    final row = await _liveRowOrNull(id);
    return row == null ? null : _toItem(row);
  }

  @override
  Future<RecurringItem> create(RecurringItemInput input) async {
    final name = _checked(input);
    return _db.transaction(() async {
      await _checkCategory(input.categoryId, allowArchived: false);
      final now = _now().toUtc();
      final row = await _db
          .into(_items)
          .insertReturning(
            RecurringItemsCompanion.insert(
              name: name,
              kind: EntryKind.expense,
              amount: input.amount.pesos,
              categoryId: input.categoryId,
              dayOfMonth: input.dayOfMonth,
              startMonth: input.startMonth.toString(),
              endMonth: Value(input.endMonth?.toString()),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
      return _toItem(row);
    });
  }

  @override
  Future<RecurringItem> update(String id, RecurringItemInput input) async {
    final name = _checked(input);
    return _db.transaction(() async {
      final current = await _liveRow(id);
      // An item keeps its archived category; switching to one is not
      // allowed.
      await _checkCategory(
        input.categoryId,
        allowArchived: input.categoryId == current.categoryId,
      );
      await _write(
        id,
        RecurringItemsCompanion(
          name: Value(name),
          amount: Value(input.amount.pesos),
          categoryId: Value(input.categoryId),
          dayOfMonth: Value(input.dayOfMonth),
          startMonth: Value(input.startMonth.toString()),
          endMonth: Value(input.endMonth?.toString()),
        ),
      );
      return _toItem(await _liveRow(id));
    });
  }

  @override
  Future<void> pause(String id) => _setActive(id, active: false);

  @override
  Future<void> resume(String id) => _setActive(id, active: true);

  @override
  Future<void> delete(String id) =>
      _write(id, RecurringItemsCompanion(deletedAt: Value(_now().toUtc())));

  Stream<List<RecurringItem>> _watchLive({required bool activeOnly}) {
    final query = _db.select(_items)
      ..where(
        (r) =>
            r.deletedAt.isNull() &
            r.kind.equalsValue(EntryKind.expense) &
            (activeOnly ? r.isActive.equals(true) : const Constant(true)),
      );
    return query.watch().map(
      (rows) => rows.map(_toItem).toList()..sort(_byName),
    );
  }

  /// By name without case or accents, then by id.
  static int _byName(RecurringItem a, RecurringItem b) {
    final byName = RecurringRules.nameKey(a.name)
        .compareTo(RecurringRules.nameKey(b.name));
    return byName != 0 ? byName : a.id.compareTo(b.id);
  }

  /// The normalized name, once [input] passes every domain rule. Throws
  /// [RecurringItemInvalid] with all the problems otherwise.
  static String _checked(RecurringItemInput input) {
    final problems = RecurringRules.check(
      name: input.name,
      amount: input.amount,
      dayOfMonth: input.dayOfMonth,
      startMonth: input.startMonth,
      endMonth: input.endMonth,
    );
    if (problems.isNotEmpty) throw RecurringItemInvalid(problems);
    return RecurringRules.normalizeName(input.name);
  }

  Future<void> _setActive(String id, {required bool active}) =>
      _db.transaction(() async {
        final row = await _liveRow(id);
        if (row.isActive == active) return;
        await _write(id, RecurringItemsCompanion(isActive: Value(active)));
      });

  /// Writes [changes] and a fresh `updatedAt` to the live item [id].
  Future<void> _write(String id, RecurringItemsCompanion changes) async {
    final updated =
        await (_db.update(_items)
              ..where((r) => r.id.equals(id) & r.deletedAt.isNull()))
            .write(changes.copyWith(updatedAt: Value(_now().toUtc())));
    if (updated == 0) throw RecurringItemNotFound(id);
  }

  Future<RecurringItemRow?> _liveRowOrNull(String id) => (_db.select(
    _items,
  )..where((r) => r.id.equals(id) & r.deletedAt.isNull())).getSingleOrNull();

  Future<RecurringItemRow> _liveRow(String id) async {
    final row = await _liveRowOrNull(id);
    if (row == null) throw RecurringItemNotFound(id);
    return row;
  }

  Future<void> _checkCategory(
    String categoryId, {
    required bool allowArchived,
  }) async {
    final category = await _categories.findById(categoryId);
    if (category == null || category.isDeleted) {
      throw RecurringCategoryNotFound(categoryId);
    }
    if (category.kind != EntryKind.expense) {
      throw RecurringCategoryNotExpense(categoryId);
    }
    if (category.isArchived && !allowArchived) {
      throw RecurringCategoryArchived(categoryId);
    }
  }

  RecurringItem _toItem(RecurringItemRow row) => RecurringItem(
    id: row.id,
    name: row.name,
    kind: row.kind,
    amount: Money(row.amount),
    categoryId: row.categoryId,
    dayOfMonth: row.dayOfMonth,
    startMonth: YearMonth.parse(row.startMonth),
    endMonth: row.endMonth == null ? null : YearMonth.parse(row.endMonth!),
    isActive: row.isActive,
  );
}
