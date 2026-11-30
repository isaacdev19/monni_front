import 'package:core/core.dart';
import 'package:drift/drift.dart';
import 'package:infrastructure/infrastructure.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/src/domain/category_icon.dart';
import 'package:monni_categories/src/domain/category_name.dart';

typedef _DefaultCategory = ({
  EntryKind kind,
  CategoryIcon icon,
  String Function(AppLocalizations l10n) name,
});

/// Categories created on first launch, in display order per kind.
///
/// No card or debt payment category: paying the card bill is not an
/// expense (it would double count).
final List<_DefaultCategory> _defaults = [
  (
    kind: EntryKind.expense,
    icon: CategoryIcon.cart,
    name: (l) => l.categoriesDefaultMarket,
  ),
  (
    kind: EntryKind.expense,
    icon: CategoryIcon.coffee,
    name: (l) => l.categoriesDefaultFood,
  ),
  (
    kind: EntryKind.expense,
    icon: CategoryIcon.car,
    name: (l) => l.categoriesDefaultTransport,
  ),
  (
    kind: EntryKind.expense,
    icon: CategoryIcon.house,
    name: (l) => l.categoriesDefaultHome,
  ),
  (
    kind: EntryKind.expense,
    icon: CategoryIcon.bolt,
    name: (l) => l.categoriesDefaultUtilities,
  ),
  (
    kind: EntryKind.expense,
    icon: CategoryIcon.wifi,
    name: (l) => l.categoriesDefaultPhoneInternet,
  ),
  (
    kind: EntryKind.expense,
    icon: CategoryIcon.heart,
    name: (l) => l.categoriesDefaultHealth,
  ),
  (
    kind: EntryKind.expense,
    icon: CategoryIcon.book,
    name: (l) => l.categoriesDefaultEducation,
  ),
  (
    kind: EntryKind.expense,
    icon: CategoryIcon.receipt,
    name: (l) => l.categoriesDefaultOtherExpenses,
  ),
  (
    kind: EntryKind.income,
    icon: CategoryIcon.arrowDown,
    name: (l) => l.categoriesDefaultSalary,
  ),
  (
    kind: EntryKind.income,
    icon: CategoryIcon.arrowDown,
    name: (l) => l.categoriesDefaultFreelance,
  ),
  (
    kind: EntryKind.income,
    icon: CategoryIcon.arrowDown,
    name: (l) => l.categoriesDefaultOtherIncome,
  ),
];

/// Creates the default categories the first time the app opens.
final class DefaultCategoriesSeeder {
  /// Creates the seeder on `db`. `now` is the clock, for tests.
  DefaultCategoriesSeeder(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final MonniDatabase _db;
  final DateTime Function() _now;

  /// Inserts the default categories, with names from [l10n], if the table
  /// has no rows at all (archived and deleted ones count). Returns whether
  /// it inserted anything.
  ///
  /// Safe to call on every launch: once seeded it does nothing, even if the
  /// user deletes every category later. The names become user data; a later
  /// language change does not rename them.
  Future<bool> seedIfEmpty(AppLocalizations l10n) => _db.transaction(() async {
    final count = countAll();
    final existing = await (_db.selectOnly(
      _db.categories,
    )..addColumns([count])).map((row) => row.read(count)!).getSingle();
    if (existing > 0) return false;

    final now = _now().toUtc();
    final nextOrder = <EntryKind, int>{};
    await _db.batch((batch) {
      batch.insertAll(_db.categories, [
        for (final category in _defaults)
          CategoriesCompanion.insert(
            name: CategoryName.parse(category.name(l10n)),
            kind: category.kind,
            icon: category.icon.name,
            sortOrder: Value(
              nextOrder.update(
                category.kind,
                (order) => order + 1,
                ifAbsent: () => 0,
              ),
            ),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
      ]);
    });
    return true;
  });
}
