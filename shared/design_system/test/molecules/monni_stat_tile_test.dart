import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<void> _pump(
  WidgetTester tester,
  MonniStatTone tone, {
  String value = r'$ 3.800.000',
  // The test font draws every glyph as a square, so text is wider than with
  // Space Grotesk; 300 px keeps the default amount at full size.
  double width = 300,
}) => pumpThemed(
  tester,
  SizedBox(
    width: width,
    child: MonniStatTile(label: 'Ingresos', value: value, tone: tone),
  ),
);

void main() {
  const colors = MonniColors.light;

  for (final (tone, fill, glyph, iconColor) in [
    (
      MonniStatTone.income,
      colors.brand.greenSoft,
      MonniIconGlyph.arrowDown,
      colors.brand.green,
    ),
    (
      MonniStatTone.expense,
      colors.brand.coralSoft,
      MonniIconGlyph.arrowUp,
      colors.status.expense,
    ),
  ]) {
    testWidgets('${tone.name}: fill, arrow and amount style', (tester) async {
      await _pump(tester, tone);

      final tile = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(MonniStatTile),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = tile.decoration! as BoxDecoration;
      expect(decoration.color, fill);
      expect(decoration.borderRadius, BorderRadius.circular(19));
      final icon = tester.widget<MonniIcon>(find.byType(MonniIcon));
      expect(icon.glyph, glyph);
      expect(icon.color, iconColor);
      final label = tester.widget<Text>(find.text('Ingresos'));
      expect(label.style!.color, colors.text.secondary);
      final value = tester.widget<Text>(find.text(r'$ 3.800.000'));
      expect(value.style!.fontFamily, MonniTypography.amountSm.fontFamily);
      expect(value.style!.fontSize, MonniTypography.amountSm.fontSize);
      expect(
        value.style!.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    });
  }

  testWidgets('a long amount shrinks, never below 11 px', (tester) async {
    await _pump(
      tester,
      MonniStatTone.expense,
      value: r'$ 999.999.999.999',
      width: 167,
    );

    final value = tester.widget<Text>(find.text(r'$ 999.999.999.999'));
    expect(value.style!.fontSize, lessThan(14));
    expect(value.style!.fontSize, greaterThanOrEqualTo(11));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reads as one element', (tester) async {
    await _pump(tester, MonniStatTone.income);

    expect(
      tester.getSemantics(find.byType(MonniStatTile)).label,
      allOf(contains('Ingresos'), contains(r'$ 3.800.000')),
    );
  });
}
