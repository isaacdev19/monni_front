import 'package:monni_categories/src/domain/category_failure.dart';

/// Rules for category names.
abstract final class CategoryName {
  /// Longest name, in characters. It fits the category option tile.
  static const int maxLength = 24;

  static final RegExp _spaces = RegExp(r'\s+');

  static const Map<String, String> _accents = {
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
  };

  /// Trims [raw] and joins repeated inner spaces.
  ///
  /// Throws [CategoryNameInvalid] when the result is empty or longer than
  /// [maxLength].
  static String parse(String raw) {
    final name = raw.trim().replaceAll(_spaces, ' ');
    if (name.isEmpty) {
      throw const CategoryNameInvalid(CategoryNameProblem.empty);
    }
    if (name.runes.length > maxLength) {
      throw const CategoryNameInvalid(CategoryNameProblem.tooLong);
    }
    return name;
  }

  /// Key used to compare names: case and accents do not matter, but `ñ`
  /// does («Año» and «Ano» are different words).
  static String key(String name) {
    final lower = name.trim().replaceAll(_spaces, ' ').toLowerCase();
    final buffer = StringBuffer();
    for (final char in lower.split('')) {
      buffer.write(_accents[char] ?? char);
    }
    return buffer.toString();
  }
}
