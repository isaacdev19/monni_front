import 'package:design_system/design_system.dart';
import 'package:monni_categories/src/domain/category_icon.dart';

/// How a category icon looks: its glyph and its tone.
///
/// The tone is not stored; it follows the icon, so every screen paints a
/// category the same way.
extension CategoryIconVisual on CategoryIcon {
  /// The design system glyph of this icon.
  MonniIconGlyph get glyph => switch (this) {
    CategoryIcon.cart => MonniIconGlyph.cart,
    CategoryIcon.coffee => MonniIconGlyph.coffee,
    CategoryIcon.car => MonniIconGlyph.car,
    CategoryIcon.house => MonniIconGlyph.house,
    CategoryIcon.bolt => MonniIconGlyph.bolt,
    CategoryIcon.wifi => MonniIconGlyph.wifi,
    CategoryIcon.heart => MonniIconGlyph.heart,
    CategoryIcon.book => MonniIconGlyph.book,
    CategoryIcon.receipt => MonniIconGlyph.receipt,
    CategoryIcon.arrowDown => MonniIconGlyph.arrowDown,
  };

  /// The tone that paints this icon.
  MonniCategoryTone get tone => switch (this) {
    CategoryIcon.cart => MonniCategoryTone.green,
    CategoryIcon.coffee => MonniCategoryTone.coral,
    CategoryIcon.car => MonniCategoryTone.blue,
    CategoryIcon.house => MonniCategoryTone.mint,
    CategoryIcon.bolt => MonniCategoryTone.yellow,
    CategoryIcon.wifi => MonniCategoryTone.blue,
    CategoryIcon.heart => MonniCategoryTone.lilac,
    CategoryIcon.book => MonniCategoryTone.green,
    CategoryIcon.receipt => MonniCategoryTone.lilac,
    CategoryIcon.arrowDown => MonniCategoryTone.green,
  };
}
