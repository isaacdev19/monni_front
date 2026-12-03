import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

const _colors = MonniColors.light;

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
  String? prefix,
  String? errorText,
  String text = '',
  double width = 346,
  List<TextInputFormatter> inputFormatters = const [],
  ValueChanged<String>? onSubmitted,
}) async {
  final field = _Field()..controller.text = text;
  addTearDown(field.dispose);
  await pumpThemed(
    tester,
    SizedBox(
      width: width,
      child: MonniFormInputRow(
        glyph: MonniIconGlyph.banknote,
        label: 'Monto',
        controller: field.controller,
        focusNode: field.focusNode,
        placeholder: '0',
        prefix: prefix,
        errorText: errorText,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        inputFormatters: inputFormatters,
        onSubmitted: onSubmitted,
      ),
    ),
  );
  return field;
}

TextStyle _style(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style!;

void main() {
  testWidgets('empty: label, gray prefix and placeholder; at least 61 px', (
    tester,
  ) async {
    await _pump(tester, prefix: r'$');

    expect(find.text('Monto'), findsOneWidget);
    expect(_style(tester, r'$ ').color, _colors.text.tertiary);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration!.hintText, '0');
    expect(field.decoration!.hintStyle!.color, _colors.text.tertiary);
    expect(field.keyboardType, TextInputType.number);
    expect(field.textInputAction, TextInputAction.next);
    expect(
      tester.getSize(find.byType(MonniFormInputRow)).height,
      greaterThanOrEqualTo(61),
    );
    expect(
      tester.getRect(find.text('Monto')).left -
          tester.getRect(find.byType(MonniFormInputRow)).left,
      MonniFormRow.textInset,
    );
  });

  testWidgets('typing: the value and the prefix turn dark and bold', (
    tester,
  ) async {
    final field = await _pump(tester, prefix: r'$');

    await tester.enterText(find.byType(TextField), '1250000');
    await tester.pump();

    expect(field.controller.text, '1250000');
    expect(_style(tester, r'$ ').color, _colors.text.primary);
    final style = tester.widget<TextField>(find.byType(TextField)).style!;
    expect(style.color, _colors.text.primary);
    expect(style.fontFamily, MonniTypography.amountRow.fontFamily);
  });

  testWidgets('a tap anywhere on the row focuses the field', (tester) async {
    final field = await _pump(tester);

    await tester.tap(find.text('Monto'));
    await tester.pump();

    expect(field.focusNode.hasFocus, isTrue);
  });

  testWidgets('input formatters and the keyboard action reach the field', (
    tester,
  ) async {
    String? submitted;
    await _pump(
      tester,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onSubmitted: (text) => submitted = text,
    );

    await tester.enterText(find.byType(TextField), '3a1');
    await tester.testTextInput.receiveAction(TextInputAction.next);

    expect(find.text('31'), findsOneWidget);
    expect(submitted, '31');
  });

  testWidgets('error: coral label and well, the message under the row', (
    tester,
  ) async {
    await _pump(tester, text: '0', errorText: 'Escribe un monto mayor a 0');

    expect(_style(tester, 'Monto').color, _colors.status.dangerText);
    expect(
      _style(tester, 'Escribe un monto mayor a 0').color,
      _colors.status.dangerText,
    );
    final well = tester.widget<Container>(
      find
          .ancestor(
            of: find.byType(MonniIcon),
            matching: find.byType(Container),
          )
          .first,
    );
    expect((well.decoration! as BoxDecoration).color, _colors.brand.coralSoft);
    expect(
      tester.getRect(find.text('Escribe un monto mayor a 0')).left -
          tester.getRect(find.byType(MonniFormInputRow)).left,
      MonniFormRow.textInset,
    );
  });

  testWidgets('screen readers: the field is called by its label and the '
      'error is announced when it shows', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, text: '0', errorText: 'Escribe un monto mayor a 0');

    expect(
      tester.getSemantics(find.byType(TextField)),
      isSemantics(label: 'Monto', isTextField: true, value: '0'),
    );
    expect(
      tester.getSemantics(find.text('Escribe un monto mayor a 0')),
      isSemantics(label: 'Escribe un monto mayor a 0', isLiveRegion: true),
    );
    // The visible label is not read twice.
    expect(find.bySemanticsLabel('Monto'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('no overflow at 200 % on a 320 px phone, with an error', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pump(
      tester,
      prefix: r'$',
      text: '999.999.999.999',
      errorText: 'Escribe un monto mayor a 0',
      width: 276,
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('the error coming and going keeps the field: its focus and '
      'what is being typed stay', (tester) async {
    final field = _Field();
    addTearDown(field.dispose);
    await pumpThemed(
      tester,
      SizedBox(
        width: 346,
        child: ListenableBuilder(
          listenable: field.controller,
          builder: (context, _) => MonniFormInputRow(
            glyph: MonniIconGlyph.calendar,
            label: 'Día del mes',
            controller: field.controller,
            focusNode: field.focusNode,
            placeholder: '1 a 31',
            errorText: field.controller.text == '3'
                ? 'Escribe un día entre 1 y 31'
                : null,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();
    final before = tester.state(find.byType(EditableText));

    await tester.enterText(find.byType(TextField), '3');
    await tester.pump();
    expect(find.text('Escribe un día entre 1 y 31'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '31');
    await tester.pump();

    expect(find.text('Escribe un día entre 1 y 31'), findsNothing);
    expect(tester.state(find.byType(EditableText)), same(before));
    expect(field.focusNode.hasFocus, isTrue);
  });
}
