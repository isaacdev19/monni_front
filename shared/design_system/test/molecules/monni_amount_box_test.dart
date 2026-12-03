import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';
import '../support/wcag.dart';

const _colors = MonniColors.light;

Future<TextEditingController> _pump(
  WidgetTester tester, {
  String text = '',
  String? helper,
  String? errorText,
  double width = 310,
}) async {
  final controller = TextEditingController(text: text);
  addTearDown(controller.dispose);
  await pumpThemed(
    tester,
    SizedBox(
      width: width,
      child: MonniAmountBox(
        label: 'Valor pagado este mes',
        currencySymbol: r'$',
        controller: controller,
        helper: helper,
        errorText: errorText,
      ),
    ),
  );
  return controller;
}

BoxDecoration _box(WidgetTester tester) =>
    tester
            .widget<Container>(
              find
                  .descendant(
                    of: find.byType(MonniAmountBox),
                    matching: find.byType(Container),
                  )
                  .first,
            )
            .decoration!
        as BoxDecoration;

void main() {
  testWidgets('label, symbol and a 22 px number; typing fills the '
      'controller', (tester) async {
    final controller = await _pump(tester);

    expect(find.text('Valor pagado este mes'), findsOneWidget);
    expect(find.text(r'$'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '1.300.000');
    expect(controller.text, '1.300.000');
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.style!.fontSize, 22);
    expect(field.keyboardType, TextInputType.number);
  });

  testWidgets('focused: selected border; a tap on the box focuses it', (
    tester,
  ) async {
    await _pump(tester, text: '1.300.000');
    expect((_box(tester).border! as Border).top.color, _colors.border.card);

    await tester.tap(find.text('Valor pagado este mes'));
    await tester.pump();

    expect((_box(tester).border! as Border).top.color, _colors.border.selected);
  });

  testWidgets('the helper is green and reads on white', (tester) async {
    await _pump(
      tester,
      helper: r'Tu valor habitual seguirá siendo $ 1.250.000.',
    );

    final helper = tester.widget<Text>(
      find.text(r'Tu valor habitual seguirá siendo $ 1.250.000.'),
    );
    expect(helper.style!.color, _colors.brand.green);
    expect(helper.style!.fontSize, 11);
    expect(
      contrastRatio(_colors.brand.green, _colors.bg.surface),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('an error replaces the helper and turns the border red', (
    tester,
  ) async {
    await _pump(
      tester,
      helper: 'Ayuda',
      errorText: 'Escribe un valor mayor a 0',
    );

    expect(find.text('Ayuda'), findsNothing);
    expect(
      tester.widget<Text>(find.text('Escribe un valor mayor a 0')).style!.color,
      _colors.status.dangerText,
    );
    expect((_box(tester).border! as Border).top.color, _colors.status.expense);
  });

  testWidgets('screen readers hear the label and the helper with the field', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, text: '1.300.000', helper: 'Solo este mes');

    final node = tester.getSemantics(find.byType(TextField));
    expect(node.label, contains('Valor pagado este mes'));
    expect(node.hint, 'Solo este mes');
    expect(node.getSemanticsData().flagsCollection.isTextField, isTrue);
    handle.dispose();
  });

  testWidgets('a long number shrinks at 200 % on a 320 px phone', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pump(tester, text: '123.456.789.012', width: 240, helper: 'Ayuda');

    expect(tester.takeException(), isNull);
    final size = tester.widget<TextField>(find.byType(TextField)).style!;
    expect(size.fontSize, lessThan(22));
    expect(size.fontSize, greaterThanOrEqualTo(11));
  });

  testWidgets('an error is a live region; a helper is not', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, text: '0', errorText: 'Escribe un monto mayor a 0');

    expect(
      tester
          .getSemantics(find.byType(TextField))
          .getSemanticsData()
          .flagsCollection
          .isLiveRegion,
      isTrue,
    );

    await _pump(tester, text: '5', helper: 'Ayuda');
    expect(
      tester
          .getSemantics(find.byType(TextField))
          .getSemanticsData()
          .flagsCollection
          .isLiveRegion,
      isFalse,
    );
    handle.dispose();
  });
}
