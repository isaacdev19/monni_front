import 'package:app/src/bootstrap.dart';
import 'package:app/src/categories/categories_providers.dart';
import 'package:app/src/database/database_provider.dart';
import 'package:core/core.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';

void main() {
  test('the provider delivers a working CategoryRepository', () async {
    final container = ProviderContainer.test(
      overrides: [
        databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
      ],
    );

    final repository = container.read(categoryRepositoryProvider);
    final created = await repository.create(
      name: 'Mascotas',
      kind: EntryKind.expense,
      icon: CategoryIcon.heart,
    );

    expect(repository, isA<CategoryRepository>());
    expect(await repository.findById(created.id), created);
  });

  test('bootstrap seeds the default categories once', () async {
    final executor = NativeDatabase.memory();
    final container = await bootstrap(
      overrides: [databaseExecutorProvider.overrideWithValue(executor)],
    );
    addTearDown(container.dispose);
    final repository = container.read(categoryRepositoryProvider);

    final expenses = await repository.watchCategories(EntryKind.expense).first;
    final incomes = await repository.watchCategories(EntryKind.income).first;
    expect(expenses, hasLength(9));
    expect(incomes, hasLength(3));

    // A second launch on the same database seeds nothing.
    expect(
      await container
          .read(defaultCategoriesSeederProvider)
          .seedIfEmpty(lookupAppLocalizations(const Locale('es'))),
      isFalse,
    );
  });
}
