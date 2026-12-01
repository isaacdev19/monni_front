import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

void main() {
  testWidgets('highlights the middle word in bold green', (tester) async {
    await pumpThemed(
      tester,
      const SizedBox(
        width: 346,
        child: MonniInlineHint(
          before: 'Usa el botón ',
          highlight: 'Registrar',
          after: ' para agregar un movimiento.',
        ),
      ),
    );

    expect(
      find.text(
        'Usa el botón Registrar para agregar un movimiento.',
        findRichText: true,
      ),
      findsOneWidget,
    );
    final rich = tester.widget<RichText>(find.byType(RichText));
    // Text.rich wraps our span in one with the default text style.
    final root = (rich.text as TextSpan).children!.single as TextSpan;
    expect(root.style!.color, MonniColors.light.text.tertiary);
    expect(root.style!.fontSize, greaterThanOrEqualTo(11));
    final highlight = root.children![1] as TextSpan;
    expect(highlight.text, 'Registrar');
    expect(highlight.style!.color, MonniColors.light.brand.green);
    expect(highlight.style!.fontWeight, FontWeight.w700);
    expect(rich.textAlign, TextAlign.center);
  });
}
