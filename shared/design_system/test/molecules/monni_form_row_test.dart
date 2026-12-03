import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';
import '../support/wcag.dart';

const _colors = MonniColors.light;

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

  testWidgets('without a value: a gray, regular placeholder', (tester) async {
    await pumpThemed(
      tester,
      const SizedBox(
        width: 346,
        child: MonniFormRow(
          glyph: MonniIconGlyph.receipt,
          label: 'Nombre',
          value: null,
          placeholder: 'Ej. Arriendo',
        ),
      ),
    );

    final style = tester.widget<Text>(find.text('Ej. Arriendo')).style!;
    expect(style.color, _colors.text.tertiary);
    expect(style.fontWeight, FontWeight.w400);
    expect(
      contrastRatio(_colors.text.tertiary, _colors.bg.surface),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('a value hides the placeholder', (tester) async {
    await pumpThemed(
      tester,
      const SizedBox(
        width: 346,
        child: MonniFormRow(
          glyph: MonniIconGlyph.receipt,
          label: 'Nombre',
          value: 'Arriendo',
          placeholder: 'Ej. Arriendo',
        ),
      ),
    );

    expect(find.text('Arriendo'), findsOneWidget);
    expect(find.text('Ej. Arriendo'), findsNothing);
  });

  testWidgets('error: coral label and icon well, the message under the '
      'label, and screen readers hear it with the row', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpThemed(
      tester,
      const SizedBox(
        width: 346,
        child: MonniFormRow(
          glyph: MonniIconGlyph.calendar,
          label: 'Día del mes',
          value: '32',
          errorText: 'Escribe un día entre 1 y 31',
        ),
      ),
    );

    expect(
      tester.widget<Text>(find.text('Día del mes')).style!.color,
      _colors.status.dangerText,
    );
    final message = tester.widget<Text>(
      find.text('Escribe un día entre 1 y 31'),
    );
    expect(message.style!.color, _colors.status.dangerText);
    expect(message.style!.fontSize, 11);
    final well = tester.widget<Container>(
      find
          .ancestor(
            of: find.byType(MonniIcon),
            matching: find.byType(Container),
          )
          .first,
    );
    expect((well.decoration! as BoxDecoration).color, _colors.brand.coralSoft);
    final row = tester.getRect(find.byType(MonniFormRow));
    final messageRect = tester.getRect(
      find.text('Escribe un día entre 1 y 31'),
    );
    expect(messageRect.left - row.left, MonniFormRow.textInset);
    expect(
      tester.getRect(find.text('Día del mes')).left - row.left,
      MonniFormRow.textInset,
    );
    expect(
      contrastRatio(_colors.status.dangerText, _colors.bg.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      find.bySemanticsLabel(
        RegExp('Día del mes.*32.*Escribe un día', dotAll: true),
      ),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.byType(MonniFormRow)),
      isSemantics(isLiveRegion: true),
    );
    handle.dispose();
  });

  testWidgets('no error, no message and the usual icon well', (tester) async {
    await pumpThemed(
      tester,
      const SizedBox(
        width: 346,
        child: MonniFormRow(
          glyph: MonniIconGlyph.calendar,
          label: 'Día del mes',
          value: '5',
        ),
      ),
    );

    expect(
      tester.widget<Text>(find.text('Día del mes')).style!.color,
      _colors.text.secondary,
    );
    expect(tester.getSize(find.byType(MonniFormRow)).height, 61);
  });

  testWidgets('chevron: 24 px in the icon color', (tester) async {
    await pumpThemed(
      tester,
      SizedBox(
        width: 346,
        child: MonniFormRow(
          glyph: MonniIconGlyph.house,
          label: 'Categoría',
          value: 'Hogar',
          trailing: MonniFormRow.chevron(),
        ),
      ),
    );

    final chevron = tester.widget<MonniIcon>(
      find.byWidgetPredicate(
        (w) => w is MonniIcon && w.glyph == MonniIconGlyph.chevron,
      ),
    );
    expect(chevron.size, 24);
    expect(chevron.color, _colors.text.icon);
  });

  testWidgets('a long error wraps at 200 % on a 320 px phone', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpThemed(
      tester,
      const SizedBox(
        width: 276,
        child: MonniFormRow(
          glyph: MonniIconGlyph.banknote,
          label: 'Monto',
          value: r'$ 0',
          errorText: 'Escribe un monto mayor a 0',
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
