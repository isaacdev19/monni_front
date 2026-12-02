import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

final class _Field {
  final controller = TextEditingController();
  final focusNode = FocusNode();

  void dispose() {
    controller.dispose();
    focusNode.dispose();
  }
}

Future<_Field> _pump(
  WidgetTester tester, {
  String text = '',
  String? errorText,
  List<TextInputFormatter> inputFormatters = const [],
}) async {
  final field = _Field()..controller.text = text;
  addTearDown(field.dispose);
  await pumpThemed(
    tester,
    MonniLimitField(
      controller: field.controller,
      focusNode: field.focusNode,
      prefix: r'$',
      placeholder: 'Sin tope',
      semanticLabel: 'Alimentación',
      inputFormatters: inputFormatters,
      errorText: errorText,
    ),
  );
  return field;
}

BoxDecoration _box(WidgetTester tester) =>
    tester
            .widget<Container>(
              find.descendant(
                of: find.byType(MonniLimitField),
                matching: find.byType(Container),
              ),
            )
            .decoration!
        as BoxDecoration;

TextField _textField(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField));

void main() {
  const colors = MonniColors.light;

  testWidgets('at rest: 128 x 42, gray, no border, right aligned', (
    tester,
  ) async {
    await _pump(tester, text: '650.000');

    expect(
      tester.getSize(find.byType(MonniLimitField)),
      const Size(MonniLimitField.width, MonniLimitField.height),
    );
    expect(_box(tester).color, colors.bg.fieldIcon);
    expect(_box(tester).border, isNull);
    final field = _textField(tester);
    expect(field.textAlign, TextAlign.end);
    // "$ " right before the number, both against the right edge.
    final symbol = tester.getRect(find.text(r'$ '));
    final number = tester.getRect(find.byType(TextField));
    expect(number.left - symbol.right, closeTo(0, 1));
    expect(
      number.right,
      closeTo(tester.getRect(find.byType(MonniLimitField)).right - 14, 1),
    );
    expect(field.style!.fontFamily, MonniTypography.amountItem.fontFamily);
    expect(
      field.style!.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
  });

  testWidgets('focused: white with a 2 px green border', (tester) async {
    final field = await _pump(tester, text: '650.000');

    field.focusNode.requestFocus();
    await tester.pump();

    expect(_box(tester).color, colors.bg.surface);
    expect(
      _box(tester).border,
      Border.all(color: colors.border.selected, width: 2),
    );
  });

  testWidgets('with an error: white with a 2 px red border, even focused', (
    tester,
  ) async {
    final field = await _pump(
      tester,
      text: '0',
      errorText: 'Escribe un monto mayor a 0',
    );
    field.focusNode.requestFocus();
    await tester.pump();

    expect(_box(tester).color, colors.bg.surface);
    expect(
      _box(tester).border,
      Border.all(color: colors.status.expense, width: 2),
    );
  });

  testWidgets('empty: the gray placeholder and no "\$"', (tester) async {
    await _pump(tester);

    final decoration = _textField(tester).decoration!;
    expect(decoration.hintText, 'Sin tope');
    // Not Figma's text/tertiary: it fails 4.5:1 on bg/field-icon.
    expect(decoration.hintStyle!.color, colors.text.secondary);
    expect(find.text(r'$ '), findsNothing);
  });

  testWidgets('typing goes through the caller formatters', (tester) async {
    final field = await _pump(
      tester,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    );

    await tester.enterText(find.byType(TextField), '12a3');

    expect(field.controller.text, '123');
  });

  testWidgets('a long amount shrinks, never below 11 px', (tester) async {
    await _pump(tester, text: '999.999.999.999');

    expect(tester.takeException(), isNull);
    final size = _textField(tester).style!.fontSize!;
    expect(size, lessThan(13));
    expect(size, greaterThanOrEqualTo(11));
  });

  testWidgets('screen readers hear the category and the error', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, text: '0', errorText: 'Escribe un monto mayor a 0');

    final node = tester.getSemantics(find.byType(TextField));
    expect(node.label, contains('Alimentación'));
    expect(node.hint, contains('Escribe un monto mayor a 0'));
    handle.dispose();
  });

  testWidgets('a one-digit value still sits right after "\$"', (tester) async {
    await _pump(tester, text: '0', errorText: 'Escribe un monto mayor a 0');

    final symbol = tester.getRect(find.text(r'$ '));
    final number = tester.getRect(find.byType(TextField));
    expect(number.left - symbol.right, closeTo(0, 1));
    expect(_textField(tester).decoration!.hintText, isNull);
  });

  testWidgets('a tap anywhere in the box focuses the field', (tester) async {
    final field = await _pump(tester);

    await tester.tapAt(
      tester.getTopLeft(find.byType(MonniLimitField)) + const Offset(16, 21),
    );
    await tester.pump();

    expect(field.focusNode.hasFocus, isTrue);
  });
}
