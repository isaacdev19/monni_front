import 'package:core/core.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';
import 'package:monni_categories/monni_categories.dart';

import '../support/test_database.dart';

void main() {
  late MonniDatabase db;
  late DriftCategoryRepository repository;

  setUp(() {
    db = openTestDatabase();
    repository = DriftCategoryRepository(db, now: steppingClock());
  });

  Future<Category> create(
    String name, {
    EntryKind kind = EntryKind.expense,
    CategoryIcon icon = CategoryIcon.cart,
  }) => repository.create(name: name, kind: kind, icon: icon);

  Future<List<String>> activeNames(EntryKind kind) async =>
      (await repository.watchCategories(kind).first)
          .map((c) => c.name)
          .toList();

  group('create', () {
    test('normalizes the name and appends to the order', () async {
      final market = await create('  Mercado  ');
      final food = await create('Comida', icon: CategoryIcon.coffee);
      final salary = await create('Salario', kind: EntryKind.income);

      expect(market.name, 'Mercado');
      expect(market.sortOrder, 0);
      expect(food.sortOrder, 1);
      expect(food.icon, CategoryIcon.coffee);
      expect(salary.sortOrder, 0);
      expect(market.isArchived, isFalse);
      expect(market.isDeleted, isFalse);
      expect(await repository.findById(market.id), market);
    });

    test('rejects an invalid name', () async {
      await expectLater(create('   '), throwsA(isA<CategoryNameInvalid>()));
      expect(await activeNames(EntryKind.expense), isEmpty);
    });

    test(
      'rejects a duplicate name of the same kind, ignoring case and accents',
      () async {
        await create('Educación');

        for (final name in ['educacion', 'EDUCACIÓN', ' Educación ']) {
          await expectLater(
            create(name),
            throwsA(isA<CategoryNameTaken>()),
            reason: name,
          );
        }
      },
    );

    test('allows the same name in the other kind', () async {
      await create('Otros');

      final income = await create('Otros', kind: EntryKind.income);

      expect(income.kind, EntryKind.income);
    });

    test('an archived name is taken, a deleted one is free', () async {
      final archived = await create('Gimnasio');
      await repository.archive(archived.id);
      await expectLater(create('Gimnasio'), throwsA(isA<CategoryNameTaken>()));

      final deleted = await create('Mascotas');
      await repository.delete(deleted.id);
      final again = await create('Mascotas');

      expect(again.id, isNot(deleted.id));
    });
  });

  group('update', () {
    test('changes name and icon and refreshes updatedAt', () async {
      final category = await create('Mercado');
      final before = await updatedAtOf(db, category.id);

      final updated = await repository.update(
        category.id,
        name: 'Supermercado',
        icon: CategoryIcon.house,
      );

      expect(updated.name, 'Supermercado');
      expect(updated.icon, CategoryIcon.house);
      expect(updated.kind, category.kind);
      expect(await updatedAtOf(db, category.id), greaterThan(before));
    });

    test('rejects a name taken by another category', () async {
      await create('Mercado');
      final food = await create('Comida');

      await expectLater(
        repository.update(food.id, name: 'mercado'),
        throwsA(isA<CategoryNameTaken>()),
      );
    });

    test('may change the case of its own name', () async {
      final category = await create('mercado');

      final updated = await repository.update(category.id, name: 'Mercado');

      expect(updated.name, 'Mercado');
    });

    test('an unknown or deleted id is not found', () async {
      await expectLater(
        repository.update('missing', name: 'X'),
        throwsA(isA<CategoryNotFound>()),
      );
      final category = await create('Mercado');
      await repository.delete(category.id);
      await expectLater(
        repository.update(category.id, name: 'X'),
        throwsA(isA<CategoryNotFound>()),
      );
    });
  });

  group('archive and restore', () {
    test('archived categories leave the active list and come back', () async {
      final market = await create('Mercado');
      await create('Comida');
      final before = await updatedAtOf(db, market.id);

      await repository.archive(market.id);

      expect(await activeNames(EntryKind.expense), ['Comida']);
      final all = await repository
          .watchCategories(EntryKind.expense, includeArchived: true)
          .first;
      expect(all.map((c) => (c.name, c.isArchived)), [
        ('Mercado', true),
        ('Comida', false),
      ]);
      expect(await updatedAtOf(db, market.id), greaterThan(before));
      expect((await repository.findById(market.id))!.isArchived, isTrue);

      await repository.restore(market.id);

      expect(await activeNames(EntryKind.expense), ['Mercado', 'Comida']);
    });

    test('an unknown id is not found', () async {
      await expectLater(
        repository.archive('missing'),
        throwsA(isA<CategoryNotFound>()),
      );
      await expectLater(
        repository.restore('missing'),
        throwsA(isA<CategoryNotFound>()),
      );
    });
  });

  group('reorder', () {
    test('sets the order of the active categories', () async {
      final a = await create('A');
      final b = await create('B');
      final c = await create('C');

      await repository.reorder(EntryKind.expense, [c.id, a.id, b.id]);

      expect(await activeNames(EntryKind.expense), ['C', 'A', 'B']);
    });

    test('only touches the rows whose order changed', () async {
      final a = await create('A');
      final b = await create('B');
      final c = await create('C');
      final aBefore = await updatedAtOf(db, a.id);

      await repository.reorder(EntryKind.expense, [a.id, c.id, b.id]);

      expect(await updatedAtOf(db, a.id), aBefore);
      expect(await updatedAtOf(db, b.id), greaterThan(aBefore));
    });

    test('rejects a list that is not exactly the active categories', () async {
      final a = await create('A');
      final b = await create('B');
      final archived = await create('Z');
      await repository.archive(archived.id);
      final income = await create('Salario', kind: EntryKind.income);

      for (final ids in [
        [a.id],
        [a.id, b.id, archived.id],
        [a.id, income.id],
        [a.id, a.id],
        [a.id, 'missing'],
      ]) {
        await expectLater(
          repository.reorder(EntryKind.expense, ids),
          throwsA(isA<CategoryOrderMismatch>()),
          reason: '$ids',
        );
      }
    });
  });

  group('lists', () {
    test('order by sortOrder, then name, without deleted ones', () async {
      final b = await create('B');
      final a = await create('A');
      final deleted = await create('C');
      await repository.delete(deleted.id);
      // Same sort order for both: the name breaks the tie.
      await db.customStatement(
        'UPDATE categories SET sort_order = 0 WHERE id IN (?, ?)',
        [a.id, b.id],
      );

      expect(await activeNames(EntryKind.expense), ['A', 'B']);
      final all = await repository
          .watchCategories(EntryKind.expense, includeArchived: true)
          .first;
      expect(all.map((c) => c.id), isNot(contains(deleted.id)));
    });

    test('the stream emits again when categories change', () async {
      final emissions = repository
          .watchCategories(EntryKind.expense)
          .map((list) => list.map((c) => c.name).toList());
      final expectation = expectLater(
        emissions,
        emitsInOrder([
          <String>[],
          ['Mercado'],
          ['Super'],
        ]),
      );

      await pumpEventQueue();
      final category = await create('Mercado');
      await pumpEventQueue();
      await repository.update(category.id, name: 'Super');

      await expectation;
    });
  });

  group('delete', () {
    late Category category;

    setUp(() async {
      category = await create('Mercado');
    });

    Future<void> insertTransaction({DateTime? deletedAt}) => db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            kind: EntryKind.expense,
            amount: 50000,
            categoryId: category.id,
            date: '2026-11-30',
            deletedAt: Value(deletedAt),
          ),
        );

    test('soft deletes a category nothing uses', () async {
      final result = await repository.delete(category.id);

      expect(result, CategoryDeletion.deleted);
      expect(await activeNames(EntryKind.expense), isEmpty);
      final found = await repository.findById(category.id);
      expect(found!.isDeleted, isTrue);
      expect(found.isArchived, isFalse);
    });

    test('archives a category with a live transaction', () async {
      await insertTransaction();

      final result = await repository.delete(category.id);

      expect(result, CategoryDeletion.archived);
      final found = await repository.findById(category.id);
      expect(found!.isArchived, isTrue);
      expect(found.isDeleted, isFalse);
    });

    test('a soft-deleted transaction does not keep the category', () async {
      await insertTransaction(deletedAt: DateTime.utc(2026, 11, 30));

      expect(await repository.delete(category.id), CategoryDeletion.deleted);
    });

    test('archives a category with a live recurring item', () async {
      await db
          .into(db.recurringItems)
          .insert(
            RecurringItemsCompanion.insert(
              name: 'Arriendo',
              kind: EntryKind.expense,
              amount: 1200000,
              categoryId: category.id,
              dayOfMonth: 5,
              startMonth: '2026-01',
            ),
          );

      expect(await repository.delete(category.id), CategoryDeletion.archived);
    });

    test('archives a category with a live budget', () async {
      await db
          .into(db.budgets)
          .insert(
            BudgetsCompanion.insert(
              month: '2026-11',
              categoryId: category.id,
              limitAmount: 800000,
            ),
          );

      expect(await repository.delete(category.id), CategoryDeletion.archived);
    });

    test('an unknown or already deleted id is not found', () async {
      await expectLater(
        repository.delete('missing'),
        throwsA(isA<CategoryNotFound>()),
      );
      await repository.delete(category.id);
      await expectLater(
        repository.delete(category.id),
        throwsA(isA<CategoryNotFound>()),
      );
    });
  });

  test('findById returns null for an id that never existed', () async {
    expect(await repository.findById('missing'), isNull);
  });
}
