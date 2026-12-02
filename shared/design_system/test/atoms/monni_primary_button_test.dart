import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

void main() {
  testWidgets('is 54 px tall, green, with the button style label', (
    tester,
  ) async {
    var taps = 0;
    await pumpThemed(
      tester,
      MonniPrimaryButton(label: 'Guardar movimiento', onPressed: () => taps++),
    );

    expect(tester.getSize(find.byType(MonniPrimaryButton)).height, 54);
    final material = tester.widget<Material>(
      find.descendant(
        of: find.byType(MonniPrimaryButton),
        matching: find.byType(Material),
      ),
    );
    expect(material.color, MonniColors.light.brand.green);
    final text = tester.widget<Text>(find.text('Guardar movimiento'));
    expect(text.style!.fontFamily, MonniTypography.buttonPrimary.fontFamily);
    expect(text.style!.fontSize, 14);
    expect(text.style!.color, MonniColors.light.text.inverse);

    await tester.tap(find.byType(MonniPrimaryButton));
    expect(taps, 1);
    expect(
      tester.getSemantics(find.byType(MonniPrimaryButton)),
      isSemantics(label: 'Guardar movimiento', isButton: true, isEnabled: true),
    );
  });

  testWidgets('a null onPressed disables it', (tester) async {
    await pumpThemed(
      tester,
      const MonniPrimaryButton(label: 'Guardar', onPressed: null),
    );

    expect(
      tester.getSemantics(find.byType(MonniPrimaryButton)),
      isSemantics(isButton: true, isEnabled: false),
    );
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
      lessThan(1),
    );
  });

  testWidgets('loading shows a spinner and ignores taps', (tester) async {
    var taps = 0;
    await pumpThemed(
      tester,
      MonniPrimaryButton(
        label: 'Guardar',
        onPressed: () => taps++,
        isLoading: true,
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Guardar'), findsNothing);
    await tester.tap(find.byType(MonniPrimaryButton));
    expect(taps, 0);
    expect(
      tester.getSemantics(find.byType(MonniPrimaryButton)),
      isSemantics(label: 'Guardar', isEnabled: false),
    );
  });

  testWidgets('shows a white icon before the label when it has a glyph', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      MonniPrimaryButton(
        label: 'Confirmar pago',
        glyph: MonniIconGlyph.check,
        onPressed: () {},
      ),
    );

    final icon = tester.widget<MonniIcon>(find.byType(MonniIcon));
    expect(icon.glyph, MonniIconGlyph.check);
    expect(icon.color, MonniColors.light.text.inverse);
    expect(
      tester.getCenter(find.byType(MonniIcon)).dx,
      lessThan(tester.getTopLeft(find.text('Confirmar pago')).dx),
    );
    expect(
      tester.getSemantics(find.byType(MonniPrimaryButton)),
      isSemantics(label: 'Confirmar pago', isButton: true),
    );
  });

  testWidgets('no glyph, no icon', (tester) async {
    await pumpThemed(
      tester,
      MonniPrimaryButton(label: 'Guardar', onPressed: () {}),
    );

    expect(find.byType(MonniIcon), findsNothing);
  });
}
