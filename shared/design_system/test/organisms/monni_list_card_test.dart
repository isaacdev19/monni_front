import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

MonniMovementRow _row(String title) => MonniMovementRow(
  title: title,
  subtitle: 'Comida',
  amount: r'− $ 18.200',
  glyph: MonniIconGlyph.coffee,
  tone: MonniCategoryTone.coral,
  amountTone: MonniAmountTone.expense,
  spacing: MonniMovementRowSpacing.card,
);

void main() {
  testWidgets('white card with inset dividers between rows', (tester) async {
    await pumpThemed(
      tester,
      SizedBox(
        width: 346,
        child: MonniListCard(
          rows: [
            for (final t in ['A', 'B', 'C', 'D']) _row(t),
          ],
        ),
      ),
    );

    expect(find.byType(MonniMovementRow), findsNWidgets(4));
    expect(find.byType(Divider), findsNWidgets(3));
    final card = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(MonniListCard),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = card.decoration! as BoxDecoration;
    expect(decoration.color, MonniColors.light.bg.surface);
    expect(decoration.borderRadius, BorderRadius.circular(20));
    expect(decoration.boxShadow, MonniShadowTheme.light.card);
    expect(
      (decoration.border! as Border).top.color,
      MonniColors.light.border.card,
    );
    expect(
      card.padding,
      const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
    );
    // Dividers sit inside the padding, so they are inset from the edges.
    expect(tester.getSize(find.byType(Divider).first).width, 346 - 2 - 2 * 14);
  });

  testWidgets('one row has no divider', (tester) async {
    await pumpThemed(
      tester,
      SizedBox(width: 346, child: MonniListCard(rows: [_row('A')])),
    );

    expect(find.byType(Divider), findsNothing);
  });

  testWidgets('a form card: no dividers and a 16 x 4 inset', (tester) async {
    await pumpThemed(
      tester,
      SizedBox(
        width: 346,
        child: MonniListCard(
          rows: [_row('A'), _row('B'), _row('C')],
          showDividers: false,
          inset: MonniListCardInset.form,
        ),
      ),
    );

    expect(find.byType(Divider), findsNothing);
    final card = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(MonniListCard),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(
      card.padding,
      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  });
}
