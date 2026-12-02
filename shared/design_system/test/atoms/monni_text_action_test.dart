import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';
import '../support/wcag.dart';

void main() {
  const colors = MonniColors.light;

  testWidgets('brand tone: green text, 44 px touch area, taps', (tester) async {
    var taps = 0;
    await pumpThemed(
      tester,
      MonniTextAction(label: 'Seguir editando', onPressed: () => taps++),
    );

    final text = tester.widget<Text>(find.text('Seguir editando'));
    expect(text.style!.color, colors.brand.green);
    expect(text.style!.fontSize, 13);
    expect(
      tester.getSize(find.byType(MonniTextAction)).height,
      greaterThanOrEqualTo(44),
    );
    await tester.tap(find.byType(MonniTextAction));
    expect(taps, 1);
    expect(
      tester.getSemantics(find.byType(MonniTextAction)),
      isSemantics(label: 'Seguir editando', isButton: true, isEnabled: true),
    );
  });

  testWidgets('danger tone: dark red that reads on the app background', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      MonniTextAction(
        label: 'Eliminar',
        tone: MonniTextActionTone.danger,
        onPressed: () {},
      ),
    );

    final color = tester.widget<Text>(find.text('Eliminar')).style!.color!;
    expect(color, colors.status.dangerText);
    expect(contrastRatio(color, colors.bg.app), greaterThanOrEqualTo(4.5));
  });

  testWidgets('a null onPressed disables it', (tester) async {
    await pumpThemed(
      tester,
      const MonniTextAction(label: 'Eliminar', onPressed: null),
    );

    expect(
      tester.getSemantics(find.byType(MonniTextAction)),
      isSemantics(label: 'Eliminar', isButton: true, isEnabled: false),
    );
  });
}
