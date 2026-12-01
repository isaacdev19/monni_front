import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<void> _pump(
  WidgetTester tester, {
  required bool selected,
  VoidCallback? onTap,
}) => pumpThemed(
  tester,
  SizedBox(
    width: 80,
    child: MonniCategoryOption(
      label: 'Mercado',
      glyph: MonniIconGlyph.cart,
      tone: MonniCategoryTone.green,
      selected: selected,
      onTap: onTap ?? () {},
    ),
  ),
);

void main() {
  testWidgets('calls onTap', (tester) async {
    var taps = 0;
    await _pump(tester, selected: false, onTap: () => taps++);

    await tester.tap(find.byType(MonniCategoryOption));

    expect(taps, 1);
  });

  testWidgets('not selected: no badge, plain border, gray label', (
    tester,
  ) async {
    await _pump(tester, selected: false);

    expect(find.byType(MonniIcon), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('Mercado')).style!.color,
      MonniColors.light.text.secondary,
    );
    expect(
      tester.getSemantics(find.byType(MonniCategoryOption)),
      isSemantics(label: 'Mercado', isButton: true, isSelected: false),
    );
  });

  testWidgets('selected: green border, shadow and check badge', (tester) async {
    await _pump(tester, selected: true);
    await tester.pumpAndSettle();

    final card = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );
    final decoration = card.decoration! as BoxDecoration;
    expect(
      (decoration.border! as Border).top.color,
      MonniColors.light.border.selected,
    );
    expect(decoration.boxShadow, MonniShadowTheme.light.selected);
    final icons = tester.widgetList<MonniIcon>(find.byType(MonniIcon));
    expect(icons.map((i) => i.glyph), contains(MonniIconGlyph.check));
    expect(
      tester.widget<Text>(find.text('Mercado')).style!.color,
      MonniColors.light.text.primary,
    );
    expect(
      tester.getSemantics(find.byType(MonniCategoryOption)),
      isSemantics(label: 'Mercado', isSelected: true),
    );
  });

  testWidgets('the label is at least 11 px', (tester) async {
    await _pump(tester, selected: false);

    expect(
      tester.widget<Text>(find.text('Mercado')).style!.fontSize,
      greaterThanOrEqualTo(11),
    );
  });
}
