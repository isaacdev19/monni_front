/// Public API of the monni_categories feature.
///
/// `DriftCategoryRepository` and `DefaultCategoriesSeeder` are exported for
/// `app` only, which builds the dependencies. Everyone else uses
/// `CategoryRepository`.
library;

export 'src/data/default_categories.dart';
export 'src/data/drift_category_repository.dart';
export 'src/domain/category.dart';
export 'src/domain/category_failure.dart';
export 'src/domain/category_icon.dart';
export 'src/domain/category_name.dart';
export 'src/domain/category_repository.dart';
export 'src/ui/category_sheet.dart';
export 'src/ui/category_visual.dart';
