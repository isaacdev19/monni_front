import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_categories/monni_categories.dart';

void main() {
  test('every category icon has its own glyph and a tone', () {
    final glyphs = {for (final icon in CategoryIcon.values) icon.glyph};

    expect(glyphs, hasLength(CategoryIcon.values.length));
    for (final icon in CategoryIcon.values) {
      expect(MonniCategoryTone.values, contains(icon.tone), reason: icon.name);
    }
  });

  test('the glyph matches the icon name', () {
    for (final icon in CategoryIcon.values) {
      expect(icon.glyph.name, icon.name);
    }
  });

  test('tones follow the default categories plan', () {
    expect(CategoryIcon.cart.tone, MonniCategoryTone.green);
    expect(CategoryIcon.coffee.tone, MonniCategoryTone.coral);
    expect(CategoryIcon.car.tone, MonniCategoryTone.blue);
    expect(CategoryIcon.house.tone, MonniCategoryTone.mint);
    expect(CategoryIcon.bolt.tone, MonniCategoryTone.yellow);
    expect(CategoryIcon.heart.tone, MonniCategoryTone.lilac);
    expect(CategoryIcon.banknote.tone, MonniCategoryTone.green);
    expect(CategoryIcon.laptop.tone, MonniCategoryTone.mint);
    expect(CategoryIcon.wallet.tone, MonniCategoryTone.blue);
  });
}
