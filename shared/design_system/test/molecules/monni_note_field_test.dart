import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

void main() {
  testWidgets('shows label and placeholder and limits the length', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await pumpThemed(
      tester,
      SizedBox(
        width: 346,
        child: MonniNoteField(
          label: 'Nota',
          placeholder: '¿Algo que quieras recordar?',
          controller: controller,
          maxLength: 5,
        ),
      ),
    );

    expect(find.text('Nota'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration!.hintText, '¿Algo que quieras recordar?');
    expect(field.decoration!.counterText, '');
    expect(field.decoration!.hintStyle!.fontSize, greaterThanOrEqualTo(11));

    await tester.enterText(find.byType(TextField), 'Almuerzo');
    expect(controller.text, 'Almue');
  });
}
