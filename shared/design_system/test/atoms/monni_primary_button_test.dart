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
      MonniPrimaryButton(label: 'Guardar transacción', onPressed: () => taps++),
    );

    expect(tester.getSize(find.byType(MonniPrimaryButton)).height, 54);
    final material = tester.widget<Material>(
      find.descendant(
        of: find.byType(MonniPrimaryButton),
        matching: find.byType(Material),
      ),
    );
    expect(material.color, MonniColors.light.brand.green);
    final text = tester.widget<Text>(find.text('Guardar transacción'));
    expect(text.style!.fontFamily, MonniTypography.buttonPrimary.fontFamily);
    expect(text.style!.fontSize, 14);
    expect(text.style!.color, MonniColors.light.text.inverse);

    await tester.tap(find.byType(MonniPrimaryButton));
    expect(taps, 1);
    expect(
      tester.getSemantics(find.byType(MonniPrimaryButton)),
      isSemantics(
        label: 'Guardar transacción',
        isButton: true,
        isEnabled: true,
      ),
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
}
