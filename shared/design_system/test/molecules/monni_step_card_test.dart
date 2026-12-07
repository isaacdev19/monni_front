import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';
import '../support/wcag.dart';

const _title = 'Registra cada compra';
const _description = 'Anótala el día que la haces, con su categoría.';

Widget _card({MonniCategoryTone tone = MonniCategoryTone.blue}) => SizedBox(
  width: 272,
  child: MonniStepCard(
    number: 1,
    tone: tone,
    title: _title,
    description: _description,
  ),
);

void main() {
  testWidgets('shows the number on its tone, the title and the description', (
    tester,
  ) async {
    await pumpThemed(tester, _card());

    const colors = MonniColors.light;
    final circle = find.ancestor(
      of: find.text('1'),
      matching: find.byType(Container),
    );
    expect(tester.getSize(circle.first), const Size.square(40));
    // At the top, next to the title, however long the description is.
    expect(
      tester.getTopLeft(circle.first) -
          tester.getTopLeft(find.byType(MonniStepCard)),
      const Offset(17, 17),
    );
    expect(
      (tester.widget<Container>(circle.first).decoration! as BoxDecoration)
          .color,
      colors.tone.blue.bg,
    );
    expect(
      tester.widget<Text>(find.text('1')).style!.color,
      colors.text.primary,
    );
    final title = tester.widget<Text>(find.text(_title)).style!;
    expect(title.fontSize, 15);
    expect(title.fontWeight, FontWeight.w600);
    expect(title.color, colors.text.primary);
    final description = tester.widget<Text>(find.text(_description)).style!;
    expect(description.fontSize, 13);
    expect(description.color, colors.text.secondary);
  });

  for (final tone in MonniCategoryTone.values) {
    test('the number reaches 4.5:1 on ${tone.name}', () {
      const colors = MonniColors.light;
      expect(
        contrastRatio(colors.text.primary, tone.colorsIn(colors.tone).bg),
        greaterThanOrEqualTo(4.5),
      );
    });
  }

  testWidgets('screen readers hear it as one item', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpThemed(tester, _card());

    expect(
      tester.getSemantics(find.byType(MonniStepCard)).label,
      '1\n$_title\n$_description',
    );
    semantics.dispose();
  });

  testWidgets('wraps at 200 % and the number stays in the circle', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpThemed(tester, SingleChildScrollView(child: _card()));

    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.text('1')).height, lessThanOrEqualTo(40));
  });
}
