import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';
import '../support/wcag.dart';

const _colors = MonniColors.light;

MonniBillCard _card({
  MonniBillStatus status = MonniBillStatus.upcoming,
  String name = 'Arriendo',
  String dateLabel = '05 Nov',
  String amount = r'$ 1.250.000',
  String semanticLabel = r'Arriendo, vence el 5 de noviembre, $ 1.250.000',
  VoidCallback? onTap,
}) => MonniBillCard(
  name: name,
  glyph: MonniIconGlyph.house,
  tone: MonniCategoryTone.lilac,
  dateLabel: dateLabel,
  amount: amount,
  status: status,
  semanticLabel: semanticLabel,
  semanticHint: 'Confirmar pago',
  onTap: onTap,
);

/// Figma's Inicio row: 108 px cards.
Future<void> _pump(WidgetTester tester, Widget card, {double width = 108}) =>
    pumpThemed(tester, SizedBox(width: width, child: card));

TextStyle _style(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style!;

Border _border(WidgetTester tester) {
  final box = tester.widget<Container>(
    find
        .descendant(
          of: find.byType(MonniBillCard),
          matching: find.byType(Container),
        )
        .first,
  );
  return (box.decoration! as BoxDecoration).border! as Border;
}

void main() {
  testWidgets('upcoming: tile, gray date, name, amount and the card border', (
    tester,
  ) async {
    await _pump(tester, _card());

    expect(find.byType(MonniCategoryTile), findsOneWidget);
    expect(find.text('Arriendo'), findsOneWidget);
    expect(find.text(r'$ 1.250.000'), findsOneWidget);
    final date = _style(tester, '05 Nov');
    expect(date.color, _colors.text.tertiary);
    expect(date.fontWeight, FontWeight.w600);
    expect(_border(tester).top.color, _colors.border.card);
    expect(tester.takeException(), isNull);
  });

  testWidgets('due today: dark date, the card border', (tester) async {
    await _pump(
      tester,
      _card(status: MonniBillStatus.dueToday, dateLabel: 'Vence hoy'),
    );

    expect(_style(tester, 'Vence hoy').color, _colors.text.primary);
    expect(_border(tester).top.color, _colors.border.card);
    expect(tester.takeException(), isNull);
  });

  testWidgets('overdue: dark red date that reads on white and a coral border', (
    tester,
  ) async {
    await _pump(
      tester,
      _card(status: MonniBillStatus.overdue, dateLabel: 'Venció 05 Nov'),
    );

    expect(_style(tester, 'Venció 05 Nov').color, _colors.status.dangerText);
    expect(
      contrastRatio(_colors.status.dangerText, _colors.bg.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(_border(tester).top.color, _colors.brand.coral);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the date sits beside the tile, never over it', (tester) async {
    await _pump(
      tester,
      _card(status: MonniBillStatus.overdue, dateLabel: 'Venció 05 Nov'),
    );

    final tile = tester.getRect(find.byType(MonniCategoryTile));
    final date = tester.getRect(find.text('Venció 05 Nov'));
    expect(date.left, greaterThanOrEqualTo(tile.right));
  });

  testWidgets('with onTap: one button with its label and hint that taps', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await _pump(tester, _card(onTap: () => taps++));

    expect(
      tester.getSemantics(find.byType(MonniBillCard)),
      isSemantics(
        label: r'Arriendo, vence el 5 de noviembre, $ 1.250.000',
        hint: 'Confirmar pago',
        isButton: true,
        hasTapAction: true,
      ),
    );
    // Nothing inside is read on its own.
    expect(find.bySemanticsLabel('Arriendo'), findsNothing);
    expect(find.bySemanticsLabel('05 Nov'), findsNothing);

    await tester.tap(find.byType(MonniCategoryTile));
    await tester.tap(find.text('05 Nov'));
    expect(taps, 2);
    handle.dispose();
  });

  testWidgets('without onTap: read, but not a button', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _card());

    expect(
      tester.getSemantics(find.byType(MonniBillCard)),
      isSemantics(label: r'Arriendo, vence el 5 de noviembre, $ 1.250.000'),
    );
    expect(find.byType(GestureDetector), findsNothing);
    handle.dispose();
  });

  testWidgets('a long name stops at two lines and a long amount shrinks', (
    tester,
  ) async {
    const name = 'Medicina prepagada familiar con odontología';
    await _pump(tester, _card(name: name, amount: r'$ 999.999.999'));

    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.text(name));
    expect(text.maxLines, 2);
    expect(text.overflow, TextOverflow.ellipsis);
    final amount = tester.widget<Text>(find.text(r'$ 999.999.999'));
    expect(amount.style!.fontSize, lessThan(12));
    expect(amount.style!.fontSize, greaterThanOrEqualTo(11));
  });

  testWidgets('at 200 % a full-width card does not overflow', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pump(
      tester,
      width: 276,
      _card(
        status: MonniBillStatus.overdue,
        name: 'Medicina prepagada familiar con odontología',
        dateLabel: 'Venció 05 Nov',
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
