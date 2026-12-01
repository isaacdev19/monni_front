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
}
