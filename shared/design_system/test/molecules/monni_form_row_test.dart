import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

void main() {
  testWidgets('shows icon, label, value and trailing; at least 61 px', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      SizedBox(
        width: 346,
        child: MonniFormRow(
          glyph: MonniIconGlyph.receipt,
          label: 'Tipo de gasto',
          value: 'Variable',
          trailing: MonniSwitch(
            value: false,
            onChanged: (_) {},
            semanticLabel: 'Tipo de gasto',
          ),
        ),
      ),
    );

    expect(find.text('Tipo de gasto'), findsOneWidget);
    expect(find.text('Variable'), findsOneWidget);
    expect(find.byType(MonniSwitch), findsOneWidget);
    expect(
      tester.getSize(find.byType(MonniFormRow)).height,
      greaterThanOrEqualTo(61),
    );
    final value = tester.widget<Text>(find.text('Variable'));
    expect(value.style!.fontFamily, MonniTypography.amountRow.fontFamily);
    for (final text in ['Tipo de gasto', 'Variable']) {
      expect(
        tester.widget<Text>(find.text(text)).style!.fontSize,
        greaterThanOrEqualTo(11),
      );
    }
  });

  testWidgets('calls onTap and is a button when tappable', (tester) async {
    var taps = 0;
    await pumpThemed(
      tester,
      SizedBox(
        width: 346,
        child: MonniFormRow(
          glyph: MonniIconGlyph.calendar,
          label: 'Fecha',
          value: 'Hoy, 4 de noviembre',
          trailing: const MonniIcon(MonniIconGlyph.chevron, size: 17),
          onTap: () => taps++,
        ),
      ),
    );

    await tester.tap(find.byType(MonniFormRow));

    expect(taps, 1);
    expect(
      tester.getSemantics(find.byType(InkWell)),
      isSemantics(isButton: true),
    );
  });
}
