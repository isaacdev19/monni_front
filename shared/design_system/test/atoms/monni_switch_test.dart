import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

void main() {
  testWidgets('is 37 x 22 and reports the new value on tap', (tester) async {
    final values = <bool>[];
    await pumpThemed(
      tester,
      MonniSwitch(value: false, onChanged: values.add, semanticLabel: 'Fijo'),
    );

    expect(tester.getSize(find.byType(MonniSwitch)), const Size(37, 22));
    await tester.tap(find.byType(MonniSwitch));
    expect(values, [true]);
  });

  testWidgets('paints the track green when on and gray when off', (
    tester,
  ) async {
    Color? trackColor() {
      final container = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      return (container.decoration! as BoxDecoration).color;
    }

    await pumpThemed(
      tester,
      MonniSwitch(value: true, onChanged: (_) {}, semanticLabel: 'Fijo'),
    );
    expect(trackColor(), MonniColors.light.brand.green);

    await pumpThemed(
      tester,
      MonniSwitch(value: false, onChanged: (_) {}, semanticLabel: 'Fijo'),
    );
    expect(trackColor(), MonniColors.light.bg.controlOff);
  });

  testWidgets('exposes toggled state and its label', (tester) async {
    await pumpThemed(
      tester,
      MonniSwitch(value: true, onChanged: (_) {}, semanticLabel: 'Fijo'),
    );

    expect(
      tester.getSemantics(find.byType(MonniSwitch)),
      isSemantics(label: 'Fijo', isToggled: true, isEnabled: true),
    );
  });

  testWidgets('a null onChanged disables it', (tester) async {
    await pumpThemed(
      tester,
      const MonniSwitch(value: false, onChanged: null, semanticLabel: 'Fijo'),
    );

    await tester.tap(find.byType(MonniSwitch));
    expect(
      tester.getSemantics(find.byType(MonniSwitch)),
      isSemantics(isEnabled: false),
    );
  });
}
