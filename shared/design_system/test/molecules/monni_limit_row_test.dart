import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<void> _pump(
  WidgetTester tester, {
  String name = 'Transporte',
  String? errorText,
  double width = 312,
}) async {
  final controller = TextEditingController(text: '300.000');
  final focusNode = FocusNode();
  addTearDown(controller.dispose);
  addTearDown(focusNode.dispose);
  await pumpThemed(
    tester,
    SizedBox(
      width: width,
      child: MonniLimitRow(
        name: name,
        glyph: MonniIconGlyph.car,
        tone: MonniCategoryTone.yellow,
        controller: controller,
        focusNode: focusNode,
        prefix: r'$',
        placeholder: 'Sin tope',
        errorText: errorText,
      ),
    ),
  );
}

void main() {
  const colors = MonniColors.light;

  testWidgets('tile, name and field on one line, no error', (tester) async {
    await _pump(tester);

    expect(find.byType(MonniCategoryTile), findsOneWidget);
    expect(find.text('Transporte'), findsOneWidget);
    expect(
      tester.widget<MonniLimitField>(find.byType(MonniLimitField)).errorText,
      isNull,
    );
    final tile = tester.getCenter(find.byType(MonniCategoryTile));
    final field = tester.getCenter(find.byType(MonniLimitField));
    expect(tile.dy, closeTo(field.dy, 0.5));
    expect(
      tester.getRect(find.byType(MonniLimitField)).right,
      closeTo(tester.getRect(find.byType(MonniLimitRow)).right, 0.5),
    );
  });

  testWidgets('with an error: red border and the message under, right '
      'aligned', (tester) async {
    await _pump(tester, errorText: 'Escribe un monto mayor a 0');

    expect(
      tester.widget<MonniLimitField>(find.byType(MonniLimitField)).errorText,
      'Escribe un monto mayor a 0',
    );
    final message = find.text('Escribe un monto mayor a 0');
    final text = tester.widget<Text>(message);
    expect(text.textAlign, TextAlign.end);
    expect(text.style!.color, colors.status.dangerText);
    expect(text.style!.fontSize, 11);
    expect(
      tester.getRect(message).top,
      greaterThan(tester.getRect(find.byType(MonniLimitField)).bottom),
    );
  });

  testWidgets('a long name is cut and the field keeps its width', (
    tester,
  ) async {
    await _pump(tester, name: 'Ocio, salidas y planes del fin de semana');

    expect(tester.takeException(), isNull);
    expect(
      tester.widget<Text>(find.textContaining('Ocio')).overflow,
      TextOverflow.ellipsis,
    );
    expect(
      tester.getSize(find.byType(MonniLimitField)).width,
      MonniLimitField.width,
    );
  });
}
