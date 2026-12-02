import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';
import '../support/wcag.dart';

const _colors = MonniColors.light;

void main() {
  testWidgets('pale green card with label, amount and a calendar', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      const SizedBox(
        width: 346,
        child: MonniHighlightCard(
          label: 'Próximos pagos',
          value: r'$ 1.720.200',
        ),
      ),
    );

    final box = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(MonniHighlightCard),
            matching: find.byType(Container),
          )
          .first,
    );
    expect((box.decoration! as BoxDecoration).color, _colors.brand.greenPale);
    final label = tester.widget<Text>(find.text('Próximos pagos')).style!;
    expect(label.color, _colors.text.sage);
    expect(
      contrastRatio(_colors.text.sage, _colors.brand.greenPale),
      greaterThanOrEqualTo(4.5),
    );
    final value = tester.widget<Text>(find.text(r'$ 1.720.200')).style!;
    expect(value.fontSize, 19);
    expect(value.fontFamily, MonniTypography.amountLg.fontFamily);
    expect(
      tester.widget<MonniIcon>(find.byType(MonniIcon)).glyph,
      MonniIconGlyph.calendar,
    );
  });

  testWidgets('screen readers hear label and amount together', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpThemed(
      tester,
      const SizedBox(
        width: 346,
        child: MonniHighlightCard(
          label: 'Pagado este mes',
          value: r'$ 1.339.900',
          glyph: MonniIconGlyph.check,
        ),
      ),
    );

    expect(
      find.bySemanticsLabel('Pagado este mes\n\$ 1.339.900'),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('a huge amount shrinks at 200 % on a 320 px phone', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpThemed(
      tester,
      const SizedBox(
        width: 276,
        child: MonniHighlightCard(
          label: 'Próximos pagos',
          value: r'$ 123.456.789.012',
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(
      tester.widget<Text>(find.text(r'$ 123.456.789.012')).style!.fontSize,
      lessThan(19),
    );
  });
}
