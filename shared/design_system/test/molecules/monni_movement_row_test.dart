import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<void> _pump(
  WidgetTester tester, {
  String title = 'Mercado',
  String subtitle = 'Alimentación · Hoy',
  String amount = r'− $ 185.400',
  MonniAmountTone amountTone = MonniAmountTone.expense,
  MonniMovementRowSpacing spacing = MonniMovementRowSpacing.list,
  VoidCallback? onTap,
  double width = 346,
}) => pumpThemed(
  tester,
  SizedBox(
    width: width,
    child: MonniMovementRow(
      title: title,
      subtitle: subtitle,
      amount: amount,
      glyph: MonniIconGlyph.cart,
      tone: MonniCategoryTone.green,
      amountTone: amountTone,
      spacing: spacing,
      onTap: onTap,
    ),
  ),
);

void main() {
  const colors = MonniColors.light;

  testWidgets('shows tile, title, subtitle and an ink expense amount', (
    tester,
  ) async {
    await _pump(tester);

    final tile = tester.widget<MonniCategoryTile>(
      find.byType(MonniCategoryTile),
    );
    expect(tile.glyph, MonniIconGlyph.cart);
    expect(tile.tone, MonniCategoryTone.green);
    final title = tester.widget<Text>(find.text('Mercado'));
    expect(title.style!.fontFamily, MonniTypography.titleItem.fontFamily);
    expect(title.style!.color, colors.text.primary);
    final subtitle = tester.widget<Text>(find.text('Alimentación · Hoy'));
    expect(subtitle.style!.color, colors.text.secondary);
    final amount = tester.widget<Text>(find.text(r'− $ 185.400'));
    expect(amount.style!.color, colors.text.primary);
    expect(
      amount.style!.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    for (final text in ['Mercado', 'Alimentación · Hoy', r'− $ 185.400']) {
      expect(
        tester.widget<Text>(find.text(text)).style!.fontSize,
        greaterThanOrEqualTo(11),
      );
    }
  });

  testWidgets('income amounts are green', (tester) async {
    await _pump(
      tester,
      title: 'Nómina',
      subtitle: 'Ingreso',
      amount: r'+ $ 3.800.000',
      amountTone: MonniAmountTone.income,
    );

    expect(
      tester.widget<Text>(find.text(r'+ $ 3.800.000')).style!.color,
      colors.brand.green,
    );
  });

  for (final (spacing, height) in [
    (MonniMovementRowSpacing.list, 10.0),
    (MonniMovementRowSpacing.card, 13.0),
  ]) {
    testWidgets('${spacing.name} spacing pads $height px', (tester) async {
      await _pump(tester, spacing: spacing);

      final padding = tester.widget<Padding>(
        find
            .descendant(
              of: find.byType(MonniMovementRow),
              matching: find.byType(Padding),
            )
            .first,
      );
      expect(padding.padding, EdgeInsets.symmetric(vertical: height));
    });
  }

  testWidgets('a long title is cut and the amount stays whole', (tester) async {
    await _pump(
      tester,
      title: 'Un nombre de movimiento demasiado largo para la fila',
      amount: r'− $ 12.345.678',
      width: 340,
    );

    expect(tester.takeException(), isNull);
    expect(
      tester.widget<Text>(find.textContaining('Un nombre')).overflow,
      TextOverflow.ellipsis,
    );
    // The amount is never cut: it shrinks instead, not below 11 px.
    final amount = find.text(r'− $ 12.345.678');
    expect(
      tester.renderObject<RenderParagraph>(amount).didExceedMaxLines,
      isFalse,
    );
    expect(
      tester.widget<Text>(amount).style!.fontSize,
      greaterThanOrEqualTo(11),
    );
  });

  testWidgets('an amount wider than its share shrinks instead of being cut', (
    tester,
  ) async {
    // The test font draws every glyph as a square, so this is far wider
    // than on a phone.
    await _pump(tester, amount: r'+ $ 1.234.567.890', width: 320);

    expect(tester.takeException(), isNull);
    final amount = find.text(r'+ $ 1.234.567.890');
    final size = tester.widget<Text>(amount).style!.fontSize!;
    expect(size, lessThan(MonniTypography.amountRow.fontSize!));
    expect(size, greaterThanOrEqualTo(11));
    expect(
      tester.renderObject<RenderParagraph>(amount).didExceedMaxLines,
      isFalse,
    );
  });

  testWidgets('calls onTap and reads as one button', (tester) async {
    var taps = 0;
    await _pump(tester, onTap: () => taps++);

    await tester.tap(find.byType(MonniMovementRow));

    expect(taps, 1);
    final semantics = tester.getSemantics(find.byType(MonniMovementRow));
    expect(semantics, isSemantics(isButton: true));
    expect(semantics.label, contains('Mercado'));
  });
}
