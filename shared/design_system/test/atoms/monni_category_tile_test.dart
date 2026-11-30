import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

void main() {
  for (final tone in MonniCategoryTone.values) {
    testWidgets('paints the ${tone.name} tone', (tester) async {
      await pumpThemed(
        tester,
        MonniCategoryTile(glyph: MonniIconGlyph.cart, tone: tone),
      );

      final colors = tone.colorsIn(MonniColors.light.tone);
      final box = tester.widget<Container>(find.byType(Container));
      final decoration = box.decoration! as BoxDecoration;
      expect(decoration.color, colors.bg);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(
        tester.getSize(find.byType(MonniCategoryTile)),
        const Size(37, 37),
      );
      final icon = tester.widget<MonniIcon>(find.byType(MonniIcon));
      expect(icon.color, colors.fg);
      expect(icon.size, 19);
    });
  }

  testWidgets('scales the icon with the tile size', (tester) async {
    await pumpThemed(
      tester,
      const MonniCategoryTile(
        glyph: MonniIconGlyph.car,
        tone: MonniCategoryTone.blue,
        size: 74,
      ),
    );

    expect(tester.getSize(find.byType(MonniCategoryTile)), const Size(74, 74));
    expect(tester.widget<MonniIcon>(find.byType(MonniIcon)).size, 38);
  });
}
