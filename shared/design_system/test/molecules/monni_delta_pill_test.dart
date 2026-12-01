import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<void> _pump(WidgetTester tester, MonniDeltaDirection direction) =>
    pumpThemed(
      tester,
      ColoredBox(
        color: MonniColors.light.brand.greenCard,
        child: MonniDeltaPill(
          label: '8,4%',
          direction: direction,
          semanticLabel: 'Sube 8,4 %',
        ),
      ),
    );

void main() {
  const colors = MonniColors.light;

  for (final (direction, glyph, fill, ink) in [
    (
      MonniDeltaDirection.up,
      MonniIconGlyph.arrowUp,
      colors.overlay.onBrandFill,
      colors.text.inverse,
    ),
    (
      MonniDeltaDirection.down,
      MonniIconGlyph.arrowDown,
      colors.brand.coralSoft,
      colors.status.dangerText,
    ),
  ]) {
    testWidgets('${direction.name}: arrow ${glyph.name} and its colors', (
      tester,
    ) async {
      await _pump(tester, direction);

      final icon = tester.widget<MonniIcon>(find.byType(MonniIcon));
      expect(icon.glyph, glyph);
      expect(icon.size, 12);
      expect(icon.color, ink);
      final pill = tester.widget<Container>(
        find.descendant(
          of: find.byType(MonniDeltaPill),
          matching: find.byType(Container),
        ),
      );
      final decoration = pill.decoration! as BoxDecoration;
      expect(decoration.color, fill);
      expect(decoration.borderRadius, BorderRadius.circular(999));
      final label = tester.widget<Text>(find.text('8,4%'));
      expect(label.style!.color, ink);
      expect(label.style!.fontSize, greaterThanOrEqualTo(11));
    });
  }

  testWidgets('flat: no arrow, white on the translucent fill', (tester) async {
    await _pump(tester, MonniDeltaDirection.flat);

    expect(find.byType(MonniIcon), findsNothing);
    expect(
      tester.widget<Text>(find.text('8,4%')).style!.color,
      colors.text.inverse,
    );
  });

  testWidgets('screen readers get the semantic label', (tester) async {
    await _pump(tester, MonniDeltaDirection.up);

    expect(
      tester.getSemantics(find.byType(MonniDeltaPill)),
      isSemantics(label: 'Sube 8,4 %'),
    );
  });
}
