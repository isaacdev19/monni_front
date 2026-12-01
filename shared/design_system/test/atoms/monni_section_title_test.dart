import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

void main() {
  testWidgets('shows the title as a header and calls the action', (
    tester,
  ) async {
    var taps = 0;
    await pumpThemed(
      tester,
      SizedBox(
        width: 346,
        child: MonniSectionTitle(
          title: 'Últimos movimientos',
          actionLabel: 'Ver todos',
          onAction: () => taps++,
        ),
      ),
    );

    final title = tester.widget<Text>(find.text('Últimos movimientos'));
    expect(title.style!.fontSize, MonniTypography.headingSection.fontSize);
    expect(title.style!.color, MonniColors.light.text.primary);
    final action = tester.widget<Text>(find.text('Ver todos'));
    expect(action.style!.color, MonniColors.light.brand.green);
    expect(action.style!.fontSize, greaterThanOrEqualTo(11));
    expect(
      tester.getSemantics(find.text('Últimos movimientos')),
      isSemantics(isHeader: true),
    );
    expect(
      tester.getSemantics(find.text('Ver todos')),
      isSemantics(label: 'Ver todos', isButton: true),
    );

    await tester.tap(find.text('Ver todos'));
    expect(taps, 1);
  });

  testWidgets('without an action label there is no action', (tester) async {
    await pumpThemed(
      tester,
      const SizedBox(
        width: 346,
        child: MonniSectionTitle(title: 'Movimientos'),
      ),
    );

    expect(find.byType(GestureDetector), findsNothing);
  });

  testWidgets('a long title is cut and keeps the action visible', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      SizedBox(
        width: 200,
        child: MonniSectionTitle(
          title: 'Un título de sección demasiado largo para la fila',
          actionLabel: 'Ver todos',
          onAction: () {},
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Ver todos'), findsOneWidget);
    expect(
      tester.widget<Text>(find.textContaining('Un título')).overflow,
      TextOverflow.ellipsis,
    );
  });
}
