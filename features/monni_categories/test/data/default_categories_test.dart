import 'package:core/core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';

import '../support/test_database.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('es'));
  late MonniDatabase db;
  late DefaultCategoriesSeeder seeder;
  late DriftCategoryRepository repository;

  setUp(() {
    db = openTestDatabase();
    seeder = DefaultCategoriesSeeder(db);
    repository = DriftCategoryRepository(db);
  });

  Future<List<Category>> listOf(EntryKind kind) =>
      repository.watchCategories(kind, includeArchived: true).first;

  test('seeds 9 expenses and 3 incomes in order, with ARB names', () async {
    expect(await seeder.seedIfEmpty(l10n), isTrue);

    final expenses = await listOf(EntryKind.expense);
    final incomes = await listOf(EntryKind.income);

    expect(expenses.map((c) => (c.name, c.icon)), [
      (l10n.categoriesDefaultMarket, CategoryIcon.cart),
      (l10n.categoriesDefaultFood, CategoryIcon.coffee),
      (l10n.categoriesDefaultTransport, CategoryIcon.car),
      (l10n.categoriesDefaultHome, CategoryIcon.house),
      (l10n.categoriesDefaultUtilities, CategoryIcon.bolt),
      (l10n.categoriesDefaultPhoneInternet, CategoryIcon.wifi),
      (l10n.categoriesDefaultHealth, CategoryIcon.heart),
      (l10n.categoriesDefaultEducation, CategoryIcon.book),
      (l10n.categoriesDefaultOtherExpenses, CategoryIcon.receipt),
    ]);
    expect(incomes.map((c) => (c.name, c.icon)), [
      (l10n.categoriesDefaultSalary, CategoryIcon.arrowDown),
      (l10n.categoriesDefaultFreelance, CategoryIcon.arrowDown),
      (l10n.categoriesDefaultOtherIncome, CategoryIcon.arrowDown),
    ]);
    expect(expenses.map((c) => c.sortOrder), List.generate(9, (i) => i));
    expect(incomes.map((c) => c.sortOrder), [0, 1, 2]);
    expect([...expenses, ...incomes].any((c) => c.isArchived), isFalse);
    expect(expenses.first.name, 'Mercado');
  });

  test('a second call changes nothing', () async {
    await seeder.seedIfEmpty(l10n);
    final before = await db.select(db.categories).get();

    expect(await seeder.seedIfEmpty(l10n), isFalse);

    expect(await db.select(db.categories).get(), before);
  });

  test('does not seed again after the user deletes everything', () async {
    await seeder.seedIfEmpty(l10n);
    for (final kind in EntryKind.values) {
      for (final category in await listOf(kind)) {
        await repository.delete(category.id);
      }
    }

    expect(await seeder.seedIfEmpty(l10n), isFalse);
    expect(await listOf(EntryKind.expense), isEmpty);
  });

  test('does not seed when the user already has a category', () async {
    await repository.create(
      name: 'Mascotas',
      kind: EntryKind.expense,
      icon: CategoryIcon.heart,
    );

    expect(await seeder.seedIfEmpty(l10n), isFalse);
    expect(await db.select(db.categories).get(), hasLength(1));
  });
}
