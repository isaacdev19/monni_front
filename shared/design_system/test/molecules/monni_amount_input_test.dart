import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<TextEditingController> _pump(
  WidgetTester tester, {
  String text = '',
  List<TextInputFormatter> formatters = const [],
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
      ),
    ),
  );
  return controller;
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
}
