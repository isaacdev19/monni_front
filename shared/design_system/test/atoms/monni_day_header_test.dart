import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<void> _pump(
  WidgetTester tester,
  String label,
  String total,
  MonniDayTotalTone tone, {
  double width = 346,
}) => pumpThemed(
  tester,
  SizedBox(
    width: width,
    child: MonniDayHeader(label: label, total: total, tone: tone),
  ),
);

void main() {
  const colors = MonniColors.light;

  testWidgets('positive day: green total', (tester) async {
    await _pump(tester, 'Hoy', r'+ $ 3.561.900', MonniDayTotalTone.positive);

    final label = tester.widget<Text>(find.text('Hoy'));
    expect(label.style!.fontFamily, MonniTypography.titleItem.fontFamily);
    expect(label.style!.color, colors.text.primary);
    final total = tester.widget<Text>(find.text(r'+ $ 3.561.900'));
    expect(total.style!.color, colors.brand.green);
    expect(
      total.style!.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    expect(tester.getSemantics(find.text('Hoy')), isSemantics(isHeader: true));
  });

  testWidgets('negative day: gray total', (tester) async {
    await _pump(tester, 'Ayer', r'− $ 106.800', MonniDayTotalTone.negative);

    expect(
      tester.widget<Text>(find.text(r'− $ 106.800')).style!.color,
      colors.text.secondary,
    );
  });

  testWidgets(r'net-zero day: gray "$ 0" with no sign', (tester) async {
    await _pump(tester, '3 de noviembre', r'$ 0', MonniDayTotalTone.zero);

    expect(
      tester.widget<Text>(find.text(r'$ 0')).style!.color,
      colors.text.secondary,
    );
  });

  testWidgets('a total that fits keeps its full size', (tester) async {
    await _pump(tester, 'Hoy', r'+ $ 3.561.900', MonniDayTotalTone.positive);

    expect(
      tester.widget<Text>(find.text(r'+ $ 3.561.900')).style!.fontSize,
      MonniTypography.amountRow.fontSize,
    );
  });

  testWidgets('a long label is cut and the total stays whole', (tester) async {
    await _pump(
      tester,
      'Miércoles 30 de diciembre de 2026, día de cierre',
      r'− $ 12.345.678',
      MonniDayTotalTone.negative,
      width: 300,
    );

    expect(tester.takeException(), isNull);
    // The total is never cut: it shrinks instead, not below 11 px.
    final total = find.text(r'− $ 12.345.678');
    expect(
      tester.renderObject<RenderParagraph>(total).didExceedMaxLines,
      isFalse,
    );
    expect(
      tester.widget<Text>(total).style!.fontSize,
      greaterThanOrEqualTo(11),
    );
    expect(
      tester.widget<Text>(find.textContaining('Miércoles')).overflow,
      TextOverflow.ellipsis,
    );
  });
}
