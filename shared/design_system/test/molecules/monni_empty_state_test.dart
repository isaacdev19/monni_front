import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<void> _pump(
  WidgetTester tester, {
  String? actionLabel,
  VoidCallback? onAction,
}) => pumpThemed(
  tester,
  SizedBox(
    width: 346,
    child: MonniEmptyState(
      title: 'No hay gastos en noviembre',
      description: 'Este mes todavía no registras gastos.',
      actionLabel: actionLabel,
      onAction: onAction,
    ),
  ),
);

void main() {
  const colors = MonniColors.light;

  testWidgets('shows the receipt icon, title as header and description', (
    tester,
  ) async {
    await _pump(tester);

    expect(
      tester.widget<MonniIcon>(find.byType(MonniIcon)).glyph,
      MonniIconGlyph.receipt,
    );
    final title = tester.widget<Text>(find.text('No hay gastos en noviembre'));
    expect(title.style!.fontSize, 17);
    expect(title.style!.color, colors.text.primary);
    expect(
      tester.getSemantics(find.text('No hay gastos en noviembre')),
      isSemantics(isHeader: true),
    );
    final description = tester.widget<Text>(
      find.text('Este mes todavía no registras gastos.'),
    );
    expect(description.style!.fontSize, 13);
    expect(description.style!.color, colors.text.secondary);
  });

  testWidgets('the icon sits in a 56 px round well', (tester) async {
    await _pump(tester);

    final well = find.ancestor(
      of: find.byType(MonniIcon),
      matching: find.byType(SizedBox),
    );
    expect(tester.getSize(well.first), const Size.square(56));
  });

  testWidgets('without an action there is no button', (tester) async {
    await _pump(tester, actionLabel: 'Ver todos');

    expect(find.text('Ver todos'), findsNothing);
  });

  testWidgets('the action is a green-soft pill that hugs its label and '
      'reports taps', (tester) async {
    var taps = 0;
    await _pump(tester, actionLabel: 'Ver todos', onAction: () => taps++);

    final label = tester.widget<Text>(find.text('Ver todos'));
    expect(label.style!.color, colors.brand.green);
    expect(label.style!.fontWeight, FontWeight.w600);
    final pill = find.ancestor(
      of: find.text('Ver todos'),
      matching: find.byType(DecoratedBox),
    );
    expect(
      (tester.widget<DecoratedBox>(pill.first).decoration as BoxDecoration)
          .color,
      colors.brand.greenSoft,
    );
    // Hugs the label: 10 px above and below, not a 100 px block.
    expect(
      tester.getSize(pill.first).height,
      closeTo(tester.getSize(find.text('Ver todos')).height + 20, 0.5),
    );
    expect(find.bySemanticsLabel('Ver todos'), findsOneWidget);

    await tester.tap(find.text('Ver todos'));
    expect(taps, 1);
  });

  testWidgets('a long title wraps without overflow', (tester) async {
    await pumpThemed(
      tester,
      const SizedBox(
        width: 260,
        child: MonniEmptyState(
          title: 'No hay ingresos en septiembre de 2026',
          description: 'Usa el botón Registrar para agregar el primero.',
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  group('primary action (Presupuesto, Figma 47:901)', () {
    Future<void> pumpPrimary(
      WidgetTester tester, {
      double width = 346,
      VoidCallback? onAction,
    }) => pumpThemed(
      tester,
      SizedBox(
        width: width,
        child: MonniEmptyState(
          glyph: MonniIconGlyph.chart,
          title: 'Aún no tienes un presupuesto',
          description:
              'Define cuánto quieres gastar en cada categoría este mes y '
              'sigue tu avance.',
          actionLabel: 'Crear presupuesto',
          onAction: onAction ?? () {},
          actionStyle: MonniEmptyStateAction.primary,
        ),
      ),
    );

    testWidgets('is the 280 px primary button and reports taps', (
      tester,
    ) async {
      var taps = 0;
      await pumpPrimary(tester, onAction: () => taps++);

      final button = find.byType(MonniPrimaryButton);
      expect(button, findsOneWidget);
      expect(
        tester.widget<MonniPrimaryButton>(button).label,
        'Crear presupuesto',
      );
      expect(tester.getSize(button).width, MonniEmptyState.primaryActionWidth);
      await tester.tap(button);
      expect(taps, 1);
    });

    testWidgets('narrower on a small phone, without overflow', (tester) async {
      await pumpPrimary(tester, width: 276);

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(MonniPrimaryButton)).width,
        lessThan(MonniEmptyState.primaryActionWidth),
      );
    });

    testWidgets('the pill stays the default', (tester) async {
      await _pump(tester, actionLabel: 'Ver todos', onAction: () {});

      expect(find.byType(MonniPrimaryButton), findsNothing);
    });
  });
}
