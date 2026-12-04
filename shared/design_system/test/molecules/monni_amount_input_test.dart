import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<TextEditingController> _pump(
  WidgetTester tester, {
  String text = '',
  List<TextInputFormatter> formatters = const [],
  String? errorText,
}) async {
  final controller = TextEditingController(text: text);
  addTearDown(controller.dispose);
  await pumpThemed(
    tester,
    SizedBox(
      width: 346,
      child: MonniAmountInput(
        label: 'Monto',
        currencySymbol: r'$',
        controller: controller,
        inputFormatters: formatters,
        errorText: errorText,
      ),
    ),
  );
  return controller;
}

Color? _lineColor(WidgetTester tester) {
  final line = tester.widget<Container>(
    find.byWidgetPredicate(
      (w) => w is Container && w.constraints?.maxWidth == 116,
    ),
  );
  return (line.decoration! as BoxDecoration).color;
}

TextStyle _amountStyle(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).style!;

void main() {
  testWidgets('shows label, symbol and a gray 0 while empty', (tester) async {
    await _pump(tester);

    expect(find.text('Monto'), findsOneWidget);
    expect(find.text(r'$'), findsOneWidget);
    final decoration = tester
        .widget<TextField>(find.byType(TextField))
        .decoration!;
    expect(decoration.hintText, '0');
    expect(decoration.hintStyle!.color, MonniColors.light.text.placeholder);
  });

  testWidgets('the amount uses Space Grotesk 43 with tabular figures', (
    tester,
  ) async {
    await _pump(tester, text: '1.344.400');

    final style = _amountStyle(tester);
    expect(style.fontFamily, MonniTypography.displayAmount.fontFamily);
    expect(style.fontSize, 43);
    expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
    expect(style.color, MonniColors.light.text.primary);
  });

  testWidgets('long amounts shrink to fit', (tester) async {
    await _pump(tester, text: '999.999.999.999');

    expect(_amountStyle(tester).fontSize, lessThan(43));
    expect(tester.takeException(), isNull);
  });

  testWidgets('applies the caller formatters while typing', (tester) async {
    final controller = await _pump(
      tester,
      formatters: [FilteringTextInputFormatter.digitsOnly],
    );

    await tester.enterText(find.byType(TextField), '12a3');

    expect(controller.text, '123');
  });

  testWidgets('without an error the line is gray and there is no message', (
    tester,
  ) async {
    await _pump(tester);

    expect(_lineColor(tester), MonniColors.light.bg.controlOff);
    expect(find.text('Escribe un monto mayor a 0'), findsNothing);
  });

  testWidgets('an error turns the line red and shows the message', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, text: '0', errorText: 'Escribe un monto mayor a 0');

    expect(_lineColor(tester), MonniColors.light.status.expense);
    final message = find.text('Escribe un monto mayor a 0');
    expect(message, findsOneWidget);
    final style = tester.widget<Text>(message).style!;
    expect(style.color, MonniColors.light.status.dangerText);
    expect(style.fontSize, 11);
    expect(
      tester.getSemantics(message),
      matchesSemantics(label: 'Escribe un monto mayor a 0', isLiveRegion: true),
    );
    semantics.dispose();
  });

  testWidgets('the error does not rebuild the field: focus stays', (
    tester,
  ) async {
    final controller = TextEditingController(text: '5');
    addTearDown(controller.dispose);
    final focus = FocusNode();
    addTearDown(focus.dispose);
    Widget field(String? error) => SizedBox(
      width: 346,
      child: MonniAmountInput(
        label: 'Monto',
        currencySymbol: r'$',
        controller: controller,
        focusNode: focus,
        errorText: error,
      ),
    );
    await pumpThemed(tester, field(null));
    focus.requestFocus();
    await tester.pump();

    await pumpThemed(tester, field('Escribe un monto mayor a 0'));

    expect(focus.hasFocus, isTrue);
  });
}
