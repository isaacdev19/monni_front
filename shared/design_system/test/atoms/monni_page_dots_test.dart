import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

void main() {
  for (var current = 0; current < 3; current++) {
    testWidgets('step ${current + 1}: only its dot is wide and green', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        MonniPageDots(count: 3, current: current, semanticLabel: 'Paso'),
      );

      final dots = find.byType(Container);
      expect(dots, findsNWidgets(3));
      for (var i = 0; i < 3; i++) {
        final active = i == current;
        expect(tester.getSize(dots.at(i)), Size(active ? 20 : 8, 8));
        final box = tester.widget<Container>(dots.at(i)).decoration!;
        expect(
          (box as BoxDecoration).color,
          active
              ? MonniColors.light.brand.green
              : MonniColors.light.bg.controlOff,
        );
      }
      expect(
        tester.getTopLeft(dots.at(1)).dx - tester.getTopRight(dots.at(0)).dx,
        6,
      );
    });
  }

  testWidgets('screen readers hear the step, also when it changes', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpThemed(
      tester,
      const MonniPageDots(count: 3, current: 1, semanticLabel: 'Paso 2 de 3'),
    );

    expect(
      tester.getSemantics(find.byType(MonniPageDots)),
      isSemantics(label: 'Paso 2 de 3', isLiveRegion: true),
    );
    semantics.dispose();
  });

  test('the current step must exist', () {
    expect(
      () => MonniPageDots(count: 3, current: 3, semanticLabel: 'Paso'),
      throwsAssertionError,
    );
  });
}
