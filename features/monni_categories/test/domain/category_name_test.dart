import 'package:flutter_test/flutter_test.dart';
import 'package:monni_categories/monni_categories.dart';

Matcher _throwsProblem(CategoryNameProblem problem) => throwsA(
  isA<CategoryNameInvalid>().having((f) => f.problem, 'problem', problem),
);

void main() {
  group('CategoryName.parse', () {
    test('trims and joins repeated spaces', () {
      expect(CategoryName.parse('  Ocio   y\tsalidas  '), 'Ocio y salidas');
    });

    test('rejects empty and blank names', () {
      expect(
        () => CategoryName.parse(''),
        _throwsProblem(CategoryNameProblem.empty),
      );
      expect(
        () => CategoryName.parse('   \n '),
        _throwsProblem(CategoryNameProblem.empty),
      );
    });

    test('accepts 24 characters and rejects 25', () {
      final longest = 'á' * CategoryName.maxLength;

      expect(CategoryName.parse(longest), longest);
      expect(
        () => CategoryName.parse('${longest}b'),
        _throwsProblem(CategoryNameProblem.tooLong),
      );
    });

    test('counts characters after trimming', () {
      final name = 'a' * CategoryName.maxLength;

      expect(CategoryName.parse('   $name   '), name);
    });
  });

  group('CategoryName.key', () {
    test('ignores case, accents and extra spaces', () {
      final key = CategoryName.key('Café');

      for (final name in ['cafe', 'CAFÉ', ' café ', 'cAfÉ']) {
        expect(CategoryName.key(name), key, reason: name);
      }
      expect(CategoryName.key('Pingüino'), CategoryName.key('pinguino'));
      expect(
        CategoryName.key('Ocio  y salidas'),
        CategoryName.key('ocio y salidas'),
      );
    });

    test('keeps ñ apart from n', () {
      expect(CategoryName.key('Año'), isNot(CategoryName.key('Ano')));
      expect(CategoryName.key('AÑO'), CategoryName.key('año'));
    });
  });
}
