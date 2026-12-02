import 'package:design_system/design_system.dart';
import 'package:design_system/src/atoms/monni_progress_donut.dart'
    show MonniDonutPainter;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<void> _pump(
  WidgetTester tester, {
  double value = 0.68,
  String label = '68',
  MonniDonutTone tone = MonniDonutTone.normal,
}) => pumpThemed(
  tester,
  ColoredBox(
    color: MonniColors.light.brand.greenCard,
    child: MonniProgressDonut(
      value: value,
      label: label,
      suffix: '%',
      tone: tone,
      semanticLabel: '$label % del presupuesto usado',
    ),
  ),
);

MonniDonutPainter _painter(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.descendant(
                of: find.byType(MonniProgressDonut),
                matching: find.byType(CustomPaint),
              ),
            )
            .painter!
        as MonniDonutPainter;

void main() {
  const colors = MonniColors.light;

  testWidgets('is 75 px with the number and a smaller "%"', (tester) async {
    await _pump(tester);

    expect(
      tester.getSize(find.byType(MonniProgressDonut)),
      const Size.square(75),
    );
    final text = tester.widget<Text>(
      find.descendant(
        of: find.byType(MonniProgressDonut),
        matching: find.byType(Text),
      ),
    );
    final spans = text.textSpan! as TextSpan;
    expect(spans.toPlainText(), '68%');
    expect(text.style!.fontSize, 18);
    expect(text.style!.color, colors.text.inverse);
    expect(
      text.style!.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    expect((spans.children!.last as TextSpan).style!.fontSize, 12);
  });

  for (final (value, tone, sweep, arc) in [
    (0.0, MonniDonutTone.normal, 0.0, colors.chart.onGreen),
    (0.68, MonniDonutTone.normal, 0.68, colors.chart.onGreen),
    (0.91, MonniDonutTone.near, 0.91, colors.status.warn),
    (1.12, MonniDonutTone.over, 1.0, colors.status.over),
  ]) {
    testWidgets('$value (${tone.name}) paints ${sweep * 100}% of the ring', (
      tester,
    ) async {
      await _pump(tester, value: value, tone: tone);

      final painter = _painter(tester);
      expect(painter.sweep, closeTo(sweep, 0.0001));
      expect(painter.arc, arc);
      expect(painter.track, colors.overlay.onBrandFill);
    });
  }

  testWidgets('"over" fills the ring even below 100 %', (tester) async {
    await _pump(tester, value: 0.4, tone: MonniDonutTone.over);

    expect(_painter(tester).sweep, 1);
  });

  testWidgets('a long number like "999" fits inside the ring', (tester) async {
    await _pump(tester, value: 9.99, label: '999', tone: MonniDonutTone.over);

    expect(tester.takeException(), isNull);
    final text = tester.getRect(
      find.descendant(
        of: find.byType(MonniProgressDonut),
        matching: find.byType(RichText),
      ),
    );
    final donut = tester.getRect(find.byType(MonniProgressDonut));
    expect(
      donut.deflate(MonniProgressDonut.strokeWidth).contains(text.center),
      isTrue,
    );
    expect(text.width, lessThanOrEqualTo(75 - 2 * 11));
  });

  testWidgets('screen readers hear one label, not the number', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);

    expect(find.bySemanticsLabel('68 % del presupuesto usado'), findsOneWidget);
    expect(find.bySemanticsLabel('68%'), findsNothing);
    handle.dispose();
  });

  test('repaints only when something changes', () {
    const a = MonniDonutPainter(
      sweep: 0.5,
      track: Color(0xFF000000),
      arc: Color(0xFFFFFFFF),
      strokeWidth: 7,
    );
    const same = MonniDonutPainter(
      sweep: 0.5,
      track: Color(0xFF000000),
      arc: Color(0xFFFFFFFF),
      strokeWidth: 7,
    );
    const other = MonniDonutPainter(
      sweep: 0.6,
      track: Color(0xFF000000),
      arc: Color(0xFFFFFFFF),
      strokeWidth: 7,
    );
    expect(a.shouldRepaint(same), isFalse);
    expect(a.shouldRepaint(other), isTrue);
  });
}
