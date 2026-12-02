import 'package:design_system/design_system.dart';
import 'package:design_system/src/atoms/monni_progress_donut.dart'
    show MonniDonutPainter;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<void> _pump(
  WidgetTester tester, {
  String available = r'$ 791.000',
  String spent = r'$ 1.709.000',
  String limit = r'$ 2.500.000',
  double progress = 0.68,
  String percent = '68',
  MonniDonutTone tone = MonniDonutTone.normal,
  MonniSummaryTone availableTone = MonniSummaryTone.positive,
  double width = 346,
}) => pumpThemed(
  tester,
  SizedBox(
    width: width,
    child: MonniBudgetSummaryCard(
      availableLabel: 'Disponible para gastar',
      available: available,
      spentLabel: 'Gastado',
      spent: spent,
      limitLabel: 'Presupuesto',
      limit: limit,
      progress: progress,
      percentLabel: percent,
      percentSuffix: '%',
      donutTone: tone,
      donutSemanticLabel: '$percent % del presupuesto usado',
      availableTone: availableTone,
    ),
  ),
);

MonniProgressDonut _donut(WidgetTester tester) =>
    tester.widget<MonniProgressDonut>(find.byType(MonniProgressDonut));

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

  testWidgets('green card with the available, the donut and the totals', (
    tester,
  ) async {
    // Wider than Figma: the test font draws square glyphs, so «$ 791.000»
    // would shrink at 346.
    await _pump(tester, width: 420);

    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(MonniBudgetSummaryCard),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect((box.decoration as BoxDecoration).color, colors.brand.greenCard);
    final available = tester.widget<Text>(find.text(r'$ 791.000'));
    expect(available.style!.fontSize, 26);
    expect(available.style!.color, colors.text.inverse);
    expect(
      tester.widget<Text>(find.text('Disponible para gastar')).style!.color,
      colors.overlay.onBrandTextMuted,
    );
    for (final text in ['Gastado', r'$ 1.709.000', 'Presupuesto']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(
      tester.widget<Text>(find.text(r'$ 2.500.000')).style!.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    expect(_donut(tester).label, '68');
    expect(_painter(tester).sweep, closeTo(0.68, 0.0001));
  });

  testWidgets('a new month: 0 and no arc', (tester) async {
    await _pump(
      tester,
      available: r'$ 2.500.000',
      spent: r'$ 0',
      progress: 0,
      percent: '0',
    );

    expect(_painter(tester).sweep, 0);
    expect(find.text(r'$ 0'), findsOneWidget);
  });

  testWidgets('near the limit: yellow arc', (tester) async {
    await _pump(
      tester,
      progress: 0.91,
      percent: '91',
      tone: MonniDonutTone.near,
    );

    expect(_painter(tester).arc, colors.status.warn);
  });

  testWidgets('over the limit: full coral ring with the real number', (
    tester,
  ) async {
    await _pump(
      tester,
      available: r'− $ 300.000',
      progress: 1.12,
      percent: '112',
      tone: MonniDonutTone.over,
    );

    expect(_painter(tester).sweep, 1);
    expect(_painter(tester).arc, colors.status.over);
    expect(_donut(tester).label, '112');
  });

  testWidgets('a negative available is coral-soft, as on Inicio', (
    tester,
  ) async {
    await _pump(
      tester,
      available: r'− $ 300.000',
      progress: 1.12,
      percent: '112',
      tone: MonniDonutTone.over,
      availableTone: MonniSummaryTone.negative,
    );

    expect(
      tester.widget<Text>(find.text(r'− $ 300.000')).style!.color,
      colors.brand.coralSoft,
    );
  });

  testWidgets('long amounts shrink and nothing overflows', (tester) async {
    await _pump(
      tester,
      available: r'$ 12.345.678',
      spent: r'$ 999.999.999',
      limit: r'$ 999.999.999',
      width: 320,
    );

    expect(tester.takeException(), isNull);
    final available = tester.widget<Text>(find.text(r'$ 12.345.678'));
    expect(
      available.style!.fontSize,
      greaterThanOrEqualTo(MonniBudgetSummaryCard.minAvailableFontSize),
    );
  });

  testWidgets('a 200% font does not overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pump(tester, width: 320);

    expect(tester.takeException(), isNull);
  });

  testWidgets('screen readers hear the donut label and each total', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);

    expect(find.bySemanticsLabel('68 % del presupuesto usado'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'Gastado\s+\$ 1\.709\.000')),
      findsOneWidget,
    );
    handle.dispose();
  });
}
