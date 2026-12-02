import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<void> _pump(
  WidgetTester tester, {
  MonniBudgetStatus status = MonniBudgetStatus.normal,
  String name = 'Alimentación',
  String? percentLabel = '70%',
  double progress = 0.7,
  String spentLabel = r'$ 452.000',
  String limitLabel = r'de $ 650.000',
  double width = 346,
}) => pumpThemed(
  tester,
  SizedBox(
    width: width,
    child: MonniBudgetRow(
      name: name,
      glyph: MonniIconGlyph.cart,
      tone: MonniCategoryTone.green,
      status: status,
      percentLabel: percentLabel,
      progress: progress,
      spentLabel: spentLabel,
      limitLabel: limitLabel,
    ),
  ),
);

Color? _textColor(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style!.color;

MonniProgressBar _bar(WidgetTester tester) =>
    tester.widget<MonniProgressBar>(find.byType(MonniProgressBar));

void main() {
  const colors = MonniColors.light;

  testWidgets('normal: green bar at its progress, gray percentage', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Alimentación'), findsOneWidget);
    expect(_textColor(tester, '70%'), colors.text.secondary);
    expect(_bar(tester).tone, MonniProgressTone.ok);
    expect(_bar(tester).value, 0.7);
    expect(_textColor(tester, r'$ 452.000'), colors.text.secondary);
    expect(_textColor(tester, r'de $ 650.000'), colors.text.tertiary);
    expect(
      tester.widget<Text>(find.text(r'$ 452.000')).style!.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
  });

  testWidgets('near the limit: yellow bar', (tester) async {
    await _pump(
      tester,
      status: MonniBudgetStatus.nearLimit,
      percentLabel: '91%',
      progress: 0.91,
    );

    expect(_bar(tester).tone, MonniProgressTone.warn);
    expect(_textColor(tester, '91%'), colors.text.secondary);
  });

  testWidgets('exceeded: full coral bar and the percentage in red', (
    tester,
  ) async {
    await _pump(
      tester,
      status: MonniBudgetStatus.exceeded,
      percentLabel: '109%',
      progress: 1.09,
    );

    expect(_bar(tester).tone, MonniProgressTone.over);
    expect(_bar(tester).value, 1);
    expect(_textColor(tester, '109%'), colors.status.dangerText);
  });

  testWidgets('no limit: no percentage, no bar, «sin tope» and lower', (
    tester,
  ) async {
    await _pump(tester);
    final withLimit = tester.getSize(find.byType(MonniBudgetRow)).height;

    await _pump(
      tester,
      name: 'Salud',
      status: MonniBudgetStatus.noLimit,
      percentLabel: null,
      spentLabel: r'$ 85.000',
      limitLabel: 'sin tope',
    );

    expect(find.byType(MonniProgressBar), findsNothing);
    expect(find.textContaining('%'), findsNothing);
    expect(find.text('sin tope'), findsOneWidget);
    expect(
      tester.getSize(find.byType(MonniBudgetRow)).height,
      lessThan(withLimit),
    );
  });

  testWidgets('the tile keeps the category tone in every status', (
    tester,
  ) async {
    for (final status in MonniBudgetStatus.values) {
      await _pump(tester, status: status);
      expect(
        tester.widget<MonniCategoryTile>(find.byType(MonniCategoryTile)).tone,
        MonniCategoryTone.green,
        reason: status.name,
      );
    }
  });

  testWidgets('screen readers hear the row as one element', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);

    final node = tester.getSemantics(find.byType(MonniBudgetRow));
    expect(node.label, contains('Alimentación'));
    expect(node.label, contains('70%'));
    expect(node.label, contains(r'$ 452.000'));
    expect(node.label, contains(r'de $ 650.000'));
    handle.dispose();
  });

  testWidgets('a long name is cut; a long amount shrinks, never cut', (
    tester,
  ) async {
    await _pump(
      tester,
      name: 'Una categoría con un nombre larguísimo para la fila',
      spentLabel: r'$ 12.345.678',
      limitLabel: r'de $ 99.999.999',
      width: 300,
    );

    expect(tester.takeException(), isNull);
    expect(
      tester.widget<Text>(find.textContaining('larguísimo')).overflow,
      TextOverflow.ellipsis,
    );
    final spent = find.text(r'$ 12.345.678');
    expect(
      tester.renderObject<RenderParagraph>(spent).didExceedMaxLines,
      isFalse,
    );
  });

  testWidgets('a 200% font does not overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pump(tester, width: 320);

    expect(tester.takeException(), isNull);
  });
}
