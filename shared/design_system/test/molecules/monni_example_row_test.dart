import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';
import '../support/wcag.dart';

const _title = 'Pago de la factura de la tarjeta';
const _description = 'No lo registres: contarías la compra dos veces.';
const _state = 'No se registra';

Widget _row(MonniExampleVariant variant) => SizedBox(
  width: 272,
  child: MonniExampleRow(
    variant: variant,
    title: _title,
    description: _description,
    semanticLabel: _state,
  ),
);

void main() {
  const colors = MonniColors.light;
  for (final (variant, background, circle, glyph) in [
    (
      MonniExampleVariant.yes,
      colors.brand.greenSoft,
      colors.brand.green,
      MonniIconGlyph.check,
    ),
    (
      MonniExampleVariant.no,
      colors.brand.coralSoft,
      colors.status.dangerText,
      MonniIconGlyph.x,
    ),
  ]) {
    testWidgets('${variant.name}: its colors and its icon', (tester) async {
      await pumpThemed(tester, _row(variant));

      BoxDecoration box(int i) =>
          tester.widget<Container>(find.byType(Container).at(i)).decoration!
              as BoxDecoration;
      expect(box(0).color, background);
      expect(box(1).color, circle);
      expect(
        tester.getSize(find.byType(Container).at(1)),
        const Size.square(32),
      );
      final icon = tester.widget<MonniIcon>(find.byType(MonniIcon));
      expect(icon.glyph, glyph);
      expect(icon.color, colors.text.inverse);
      expect(
        tester.widget<Text>(find.text(_title)).style!.color,
        colors.text.primary,
      );
      expect(
        tester.widget<Text>(find.text(_description)).style!.color,
        colors.text.icon,
      );
    });

    test('${variant.name}: both texts and the icon are readable', () {
      for (final text in [colors.text.primary, colors.text.icon]) {
        expect(contrastRatio(text, background), greaterThanOrEqualTo(4.5));
      }
      expect(
        contrastRatio(colors.text.inverse, circle),
        greaterThanOrEqualTo(4.5),
      );
    });
  }

  testWidgets('screen readers hear yes or no first, as one item', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpThemed(tester, _row(MonniExampleVariant.no));

    expect(
      tester.getSemantics(find.byType(MonniExampleRow)).label,
      '$_state\n$_title\n$_description',
    );
    semantics.dispose();
  });

  testWidgets('wraps without overflow at 200 %', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpThemed(
      tester,
      SingleChildScrollView(child: _row(MonniExampleVariant.no)),
    );

    expect(tester.takeException(), isNull);
  });
}
