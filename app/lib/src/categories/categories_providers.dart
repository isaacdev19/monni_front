import 'package:app/src/database/database_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monni_categories/monni_categories.dart';

/// The categories repository. Typed as [CategoryRepository] so readers
/// depend on the interface only.
final Provider<CategoryRepository> categoryRepositoryProvider =
    Provider<CategoryRepository>(
      (ref) => DriftCategoryRepository(ref.watch(databaseProvider)),
    );

/// Creates the default categories on first launch (see `bootstrap`).
final Provider<DefaultCategoriesSeeder> defaultCategoriesSeederProvider =
    Provider<DefaultCategoriesSeeder>(
      (ref) => DefaultCategoriesSeeder(ref.watch(databaseProvider)),
    );
