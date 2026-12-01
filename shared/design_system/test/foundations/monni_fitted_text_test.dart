import 'package:design_system/src/foundations/monni_fitted_text.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Text> _pump(WidgetTester tester, String text, double width) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Center(
        child: SizedBox(
          width: width,
          child: MonniFittedText(text, style: MonniTypography.amountSm),
        ),
      ),
    ),
  );
  return tester.widget<Text>(find.text(text));
}

void main() {
  testWidgets('keeps the full size when the text fits', (tester) async {
    final text = await _pump(tester, r'$ 3.800.000', 300);

    expect(text.style!.fontSize, MonniTypography.amountSm.fontSize);
  });

  testWidgets('shrinks a long text to fit', (tester) async {
    final text = await _pump(tester, r'$ 12.345.678', 120);

    expect(text.style!.fontSize, lessThan(14));
    expect(text.style!.fontSize, greaterThanOrEqualTo(11));
    expect(tester.takeException(), isNull);
  });

  testWidgets('never goes below 11 px and cuts with an ellipsis', (
    tester,
  ) async {
    final text = await _pump(tester, r'$ 999.999.999.999', 40);

    expect(text.style!.fontSize, 11);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(text.maxLines, 1);
    expect(tester.takeException(), isNull);
  });
}
