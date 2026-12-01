import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<void> _pump(
  WidgetTester tester, {
  String amount = r'$ 2.455.600',
  String? deltaLabel = '8,4%',
  MonniDeltaDirection direction = MonniDeltaDirection.up,
}) => pumpThemed(
  tester,
  SizedBox(
    width: 346,
    child: MonniSummaryCard(
      label: 'Disponible del mes',
      amount: amount,
      deltaLabel: deltaLabel,
      deltaDirection: direction,
      deltaCaption: 'vs. mes anterior',
    ),
  ),
);

void main() {
  const colors = MonniColors.light;

  testWidgets('green card with label, amount and variation, as in Figma', (
    tester,
  ) async {
    await _pump(tester);

    final card = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(MonniSummaryCard),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = card.decoration! as BoxDecoration;
    expect(decoration.color, colors.brand.greenCard);
    expect(decoration.borderRadius, BorderRadius.circular(27));
    expect(decoration.boxShadow, MonniShadowTheme.light.raised);

    final label = tester.widget<Text>(find.text('Disponible del mes'));
    expect(label.style!.color, colors.overlay.onBrandTextMuted);
    final amount = tester.widget<Text>(find.text(r'$ 2.455.600'));
    expect(amount.style!.fontFamily, MonniTypography.displayBalance.fontFamily);
    expect(amount.style!.color, colors.text.inverse);
    expect(
      amount.style!.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    final pill = tester.widget<MonniDeltaPill>(find.byType(MonniDeltaPill));
    expect(pill.label, '8,4%');
    expect(pill.direction, MonniDeltaDirection.up);
    final caption = tester.widget<Text>(find.text('vs. mes anterior'));
    expect(caption.style!.color, colors.overlay.onBrandTextMuted);
    expect(caption.style!.fontSize, greaterThanOrEqualTo(11));
  });

  testWidgets('a negative change uses the down pill', (tester) async {
    await _pump(tester, direction: MonniDeltaDirection.down);

    expect(
      tester.widget<MonniDeltaPill>(find.byType(MonniDeltaPill)).direction,
      MonniDeltaDirection.down,
    );
  });

  testWidgets('without a previous month there is no variation row', (
    tester,
  ) async {
    await _pump(tester, deltaLabel: null);

    expect(find.byType(MonniDeltaPill), findsNothing);
    expect(find.text('vs. mes anterior'), findsNothing);
  });

  testWidgets('fills the width with or without the variation row', (
    tester,
  ) async {
    for (final delta in ['8,4%', null]) {
      await pumpThemed(
        tester,
        SizedBox(
          width: 346,
          child: Column(
            children: [
              MonniSummaryCard(
                label: 'Disponible del mes',
                amount: r'$ 2.455.600',
                deltaLabel: delta,
              ),
            ],
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(MonniSummaryCard)).width,
        346,
        reason: 'delta $delta',
      );
    }
  });

  testWidgets('a negative available keeps the green card', (tester) async {
    await _pump(
      tester,
      amount: r'−$ 245.600',
      direction: MonniDeltaDirection.down,
    );

    expect(find.text(r'−$ 245.600'), findsOneWidget);
    final card = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(MonniSummaryCard),
            matching: find.byType(Container),
          )
          .first,
    );
    expect((card.decoration! as BoxDecoration).color, colors.brand.greenCard);
  });

  testWidgets('a long amount shrinks, not below 22 px', (tester) async {
    await _pump(tester, amount: r'$ 999.999.999.999');

    final amount = tester.widget<Text>(find.text(r'$ 999.999.999.999'));
    expect(amount.style!.fontSize, lessThan(34));
    expect(
      amount.style!.fontSize,
      greaterThanOrEqualTo(MonniSummaryCard.minAmountFontSize),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('reads as one element', (tester) async {
    await _pump(tester);

    final label = tester.getSemantics(find.byType(MonniSummaryCard)).label;
    expect(label, contains('Disponible del mes'));
    expect(label, contains(r'$ 2.455.600'));
  });
}
