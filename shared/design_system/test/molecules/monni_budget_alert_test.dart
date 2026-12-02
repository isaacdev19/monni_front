import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<void> _pump(
  WidgetTester tester,
  MonniBudgetAlertLevel level, {
  String message = 'Transporte va en 91% de su tope',
  double width = 346,
}) => pumpThemed(
  tester,
  SizedBox(
    width: width,
    child: MonniBudgetAlert(level: level, message: message),
  ),
);

Color? _fill(WidgetTester tester) =>
    (tester
                .widget<DecoratedBox>(
                  find
                      .descendant(
                        of: find.byType(MonniBudgetAlert),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration)
        .color;

void main() {
  const colors = MonniColors.light;

  for (final (level, fill, bell) in [
    (MonniBudgetAlertLevel.near, colors.tone.yellow.bg, colors.tone.yellow.fg),
    (
      MonniBudgetAlertLevel.exceeded,
      colors.brand.coralSoft,
      colors.status.dangerText,
    ),
  ]) {
    testWidgets('${level.name}: its fill and bell color', (tester) async {
      await _pump(tester, level);

      expect(_fill(tester), fill);
      final icon = tester.widget<MonniIcon>(find.byType(MonniIcon));
      expect(icon.glyph, MonniIconGlyph.bell);
      expect(icon.color, bell);
      final text = tester.widget<Text>(
        find.text('Transporte va en 91% de su tope'),
      );
      expect(text.style!.color, colors.text.primary);
      expect(text.style!.fontSize, 13);
    });
  }

  testWidgets('a long message wraps without overflow', (tester) async {
    await _pump(
      tester,
      MonniBudgetAlertLevel.exceeded,
      message:
          'Ocio, salidas y entretenimiento del fin de semana superó su tope '
          r'por $ 1.230.000 este mes',
      width: 300,
    );

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(MonniBudgetAlert)).height,
      greaterThan(42),
    );
  });

  testWidgets('screen readers hear only the message', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, MonniBudgetAlertLevel.near);

    expect(
      find.bySemanticsLabel('Transporte va en 91% de su tope'),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('a semantic label replaces the message for screen readers '
      'only', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpThemed(
      tester,
      const SizedBox(
        width: 346,
        child: MonniBudgetAlert(
          level: MonniBudgetAlertLevel.exceeded,
          message: r'Ocio y salidas superó su tope por $ 30.000',
          semanticLabel:
              r'Tope superado: Ocio y salidas superó su tope por $ 30.000',
        ),
      ),
    );

    expect(
      find.bySemanticsLabel(
        r'Tope superado: Ocio y salidas superó su tope por $ 30.000',
      ),
      findsOneWidget,
    );
    expect(
      find.text(r'Ocio y salidas superó su tope por $ 30.000'),
      findsOneWidget,
    );
    handle.dispose();
  });
}
