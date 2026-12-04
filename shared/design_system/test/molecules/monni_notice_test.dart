import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

const _title = 'Copiamos tu presupuesto de noviembre';
const _description = 'Puedes ajustar los topes cuando quieras con Editar.';

Future<void> _pump(WidgetTester tester, {double width = 346}) => pumpThemed(
  tester,
  SizedBox(
    width: width,
    child: const MonniNotice(title: _title, description: _description),
  ),
);

void main() {
  const colors = MonniColors.light;

  testWidgets('green-soft band with a green check, title and description', (
    tester,
  ) async {
    await _pump(tester);

    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(MonniNotice),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect((box.decoration as BoxDecoration).color, colors.brand.greenSoft);
    final icon = tester.widget<MonniIcon>(find.byType(MonniIcon));
    expect(icon.glyph, MonniIconGlyph.check);
    expect(icon.color, colors.brand.green);
    final title = tester.widget<Text>(find.text(_title));
    expect(title.style!.fontWeight, FontWeight.w600);
    expect(title.style!.color, colors.text.primary);
    final description = tester.widget<Text>(find.text(_description));
    expect(description.style!.fontSize, 12);
    expect(description.style!.color, colors.text.icon);
    // It hugs its text instead of filling the height (the test font is
    // wider than Inter, so it wraps more than the 72 px band in Figma).
    expect(tester.getSize(find.byType(MonniNotice)).height, lessThan(200));
  });

  testWidgets('the text wraps on a narrow screen', (tester) async {
    await _pump(tester, width: 240);

    expect(tester.takeException(), isNull);
  });

  testWidgets('screen readers hear title and description together', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);

    final node = tester.getSemantics(find.byType(MonniNotice));
    expect(node.label, contains(_title));
    expect(node.label, contains(_description));
    handle.dispose();
  });

  testWidgets('card: white with a border, the check in a green-soft well', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      const SizedBox(
        width: 346,
        child: MonniNotice(
          title: 'Todo al día',
          description: 'No tienes pagos fijos pendientes este mes.',
          variant: MonniNoticeVariant.card,
        ),
      ),
    );

    final boxes = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(MonniNotice),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((box) => box.decoration as BoxDecoration)
        .toList();
    expect(boxes.first.color, colors.bg.surface);
    expect((boxes.first.border! as Border).top.color, colors.border.card);
    expect(boxes.first.borderRadius, BorderRadius.circular(18));
    // The well around the check.
    expect(boxes[1].color, colors.brand.greenSoft);
    expect(
      tester.getSize(
        find.ancestor(
          of: find.byType(MonniIcon),
          matching: find.byType(Container),
        ),
      ),
      const Size(37, 37),
    );
    expect(
      tester.widget<MonniIcon>(find.byType(MonniIcon)).color,
      colors.brand.green,
    );
    final title = tester.widget<Text>(find.text('Todo al día'));
    expect(title.style!.fontWeight, FontWeight.w500);
    expect(title.style!.color, colors.text.primary);
    expect(
      tester
          .widget<Text>(find.text('No tienes pagos fijos pendientes este mes.'))
          .style!
          .color,
      colors.text.secondary,
    );
  });
}
