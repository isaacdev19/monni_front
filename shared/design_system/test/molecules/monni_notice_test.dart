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
}
