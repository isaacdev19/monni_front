import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

void main() {
  testWidgets('shows the initial in a green square and the name', (
    tester,
  ) async {
    await pumpThemed(tester, const MonniBrandMark(name: 'monni'));

    final initial = tester.widget<Text>(find.text('m'));
    expect(initial.style!.fontFamily, MonniTypography.brandMark.fontFamily);
    expect(initial.style!.color, MonniColors.light.text.inverse);
    final name = tester.widget<Text>(find.text('monni'));
    expect(name.style!.fontSize, MonniTypography.brandWordmark.fontSize);
    expect(name.style!.color, MonniColors.light.text.primary);
    final square = tester.widget<Container>(find.byType(Container));
    expect(
      (square.decoration! as BoxDecoration).color,
      MonniColors.light.brand.green,
    );
    expect(
      tester.getSize(find.byType(Container)),
      const Size.square(MonniBrandMark.markSize),
    );
    expect(
      tester.getSemantics(find.byType(MonniBrandMark)),
      isSemantics(label: 'monni'),
    );
  });

  testWidgets('can show only the mark', (tester) async {
    await pumpThemed(
      tester,
      const MonniBrandMark(name: 'monni', showName: false),
    );

    expect(find.text('m'), findsOneWidget);
    expect(find.text('monni'), findsNothing);
  });

  testWidgets('round is an 88 circle with a 44 initial that ignores the font '
      'size', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpThemed(tester, const MonniBrandMark.round(name: 'monni'));

    expect(find.text('monni'), findsNothing);
    expect(tester.getSize(find.byType(Container)), const Size.square(88));
    final circle = tester.widget<Container>(find.byType(Container));
    expect(
      (circle.decoration! as BoxDecoration).borderRadius,
      BorderRadius.circular(44),
    );
    final initial = tester.widget<Text>(find.text('m'));
    expect(initial.style!.fontSize, 44);
    expect(initial.textScaler, TextScaler.noScaling);
    expect(
      tester.getSemantics(find.byType(MonniBrandMark)),
      isSemantics(label: 'monni'),
    );
  });
}
