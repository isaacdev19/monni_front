import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<void> _pump(
  WidgetTester tester, {
  String? value = r'$ 2.455.600',
  MonniValueTone tone = MonniValueTone.positive,
  double width = 346,
}) => pumpThemed(
  tester,
  SizedBox(
    width: width,
    child: MonniPageHeader(
      overline: 'Noviembre 2026',
      title: 'Movimientos',
      trailingLabel: value == null ? null : 'Balance del mes',
      trailingValue: value,
      trailingTone: tone,
    ),
  ),
);

void main() {
  const colors = MonniColors.light;

  testWidgets('shows overline, title as header and the balance', (
    tester,
  ) async {
    await _pump(tester);

    final overline = tester.widget<Text>(find.text('Noviembre 2026'));
    expect(overline.style!.fontSize, 11);
    expect(overline.style!.color, colors.text.secondary);
    final title = tester.widget<Text>(find.text('Movimientos'));
    expect(title.style!.fontSize, MonniTypography.headingPage.fontSize);
    expect(
      tester.getSemantics(find.text('Movimientos')),
      isSemantics(isHeader: true),
    );
    expect(find.text('Balance del mes'), findsOneWidget);
    final value = tester.widget<Text>(find.text(r'$ 2.455.600'));
    expect(value.style!.color, colors.brand.green);
    expect(value.style!.fontFamily, MonniTypography.amountItem.fontFamily);
    expect(
      value.style!.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
  });

  testWidgets('the value sits at the right edge', (tester) async {
    await _pump(tester);

    final header = tester.getRect(find.byType(MonniPageHeader));
    final value = tester.getRect(find.text(r'$ 2.455.600'));
    expect(value.right, closeTo(header.right, 0.5));
  });

  for (final (tone, color) in [
    (MonniValueTone.negative, colors.status.dangerText),
    (MonniValueTone.neutral, colors.text.primary),
    (MonniValueTone.zero, colors.text.secondary),
  ]) {
    testWidgets('${tone.name} value color', (tester) async {
      await _pump(tester, value: r'−$ 120.000', tone: tone);

      expect(tester.widget<Text>(find.text(r'−$ 120.000')).style!.color, color);
    });
  }

  testWidgets('without a value there is no right block', (tester) async {
    await _pump(tester, value: null);

    expect(find.text('Balance del mes'), findsNothing);
    expect(find.text('Movimientos'), findsOneWidget);
  });

  testWidgets('a long value shrinks, never below 11 px', (tester) async {
    await _pump(tester, value: r'$ 999.999.999.999', width: 300);

    final value = tester.widget<Text>(find.text(r'$ 999.999.999.999'));
    expect(value.style!.fontSize, greaterThanOrEqualTo(11));
    expect(tester.takeException(), isNull);
  });
}
