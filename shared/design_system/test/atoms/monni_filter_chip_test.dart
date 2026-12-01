import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

BoxDecoration _decoration(WidgetTester tester) =>
    tester.widget<AnimatedContainer>(find.byType(AnimatedContainer)).decoration!
        as BoxDecoration;

Color? _labelColor(WidgetTester tester, String label) =>
    tester.widget<Text>(find.text(label)).style!.color;

void main() {
  const colors = MonniColors.light;

  testWidgets('inactive: white with a border and gray text', (tester) async {
    await pumpThemed(
      tester,
      MonniFilterChip(label: 'Gastos', selected: false, onTap: () {}),
    );

    final decoration = _decoration(tester);
    expect(decoration.color, colors.bg.surface);
    expect((decoration.border! as Border).top.color, colors.border.control);
    expect(_labelColor(tester, 'Gastos'), colors.text.secondary);
    expect(
      tester.getSemantics(find.byType(MonniFilterChip)),
      isSemantics(label: 'Gastos', isButton: true, isSelected: false),
    );
  });

  for (final (tone, fill) in [
    (MonniFilterChipTone.neutral, colors.brand.green),
    (MonniFilterChipTone.expense, colors.status.expense),
    (MonniFilterChipTone.income, colors.status.income),
  ]) {
    testWidgets('selected ${tone.name}: filled with white text', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        MonniFilterChip(
          label: 'Todos',
          selected: true,
          tone: tone,
          onTap: () {},
        ),
      );
      await tester.pumpAndSettle();

      expect(_decoration(tester).color, fill);
      expect(_labelColor(tester, 'Todos'), colors.text.inverse);
      expect(
        tester.getSemantics(find.byType(MonniFilterChip)),
        isSemantics(isSelected: true),
      );
    });
  }

  testWidgets('calls onTap and the label is at least 11 px', (tester) async {
    var taps = 0;
    await pumpThemed(
      tester,
      MonniFilterChip(label: 'Ingresos', selected: false, onTap: () => taps++),
    );

    await tester.tap(find.byType(MonniFilterChip));

    expect(taps, 1);
    expect(
      tester.widget<Text>(find.text('Ingresos')).style!.fontSize,
      greaterThanOrEqualTo(11),
    );
  });
}
