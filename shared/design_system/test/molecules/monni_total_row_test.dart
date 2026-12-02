import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<void> _pump(
  WidgetTester tester, {
  String value = r'$ 2.500.000',
  double width = 346,
}) => pumpThemed(
  tester,
  SizedBox(
    width: width,
    child: MonniTotalRow(label: 'Presupuesto total', value: value),
  ),
);

void main() {
  const colors = MonniColors.light;

  // The test font draws every glyph as a square, much wider than Space
  // Grotesk, so these widths leave the room a real phone leaves.
  testWidgets('gray label on the left, big total on the right', (tester) async {
    await _pump(tester, width: 500);

    final label = tester.widget<Text>(find.text('Presupuesto total'));
    expect(label.style!.fontSize, 12);
    expect(label.style!.color, colors.text.secondary);
    final value = tester.widget<Text>(find.text(r'$ 2.500.000'));
    expect(value.style!.fontSize, 18);
    expect(value.style!.color, colors.text.primary);
    expect(
      value.style!.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    expect(
      tester.getRect(find.text(r'$ 2.500.000')).right,
      closeTo(tester.getRect(find.byType(MonniTotalRow)).right - 4, 0.5),
    );
  });

  testWidgets('a long total shrinks instead of being cut', (tester) async {
    await _pump(tester, value: r'$ 999.999.999.999', width: 420);

    expect(tester.takeException(), isNull);
    final value = find.text(r'$ 999.999.999.999');
    expect(tester.widget<Text>(value).style!.fontSize, lessThan(18));
    expect(
      tester.renderObject<RenderParagraph>(value).didExceedMaxLines,
      isFalse,
    );
  });

  testWidgets('a 200% font on a narrow row wraps the label, no overflow', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pump(tester, width: 276);

    // The test font is far wider than Space Grotesk, so the total may
    // shrink to its floor here; what matters is that nothing overflows.
    expect(tester.takeException(), isNull);
    expect(find.text(r'$ 2.500.000'), findsOneWidget);
  });
}
