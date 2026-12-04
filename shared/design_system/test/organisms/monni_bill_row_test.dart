import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

MonniBillCard _card(String name, {VoidCallback? onTap}) => MonniBillCard(
  key: ValueKey(name),
  name: name,
  glyph: MonniIconGlyph.house,
  tone: MonniCategoryTone.lilac,
  dateLabel: '05 Nov',
  amount: r'$ 1.250.000',
  status: MonniBillStatus.upcoming,
  semanticLabel: name,
  onTap: onTap,
);

Future<void> _pump(
  WidgetTester tester,
  List<MonniBillCard> cards, {
  double width = 346,
}) => pumpThemed(
  tester,
  SizedBox(
    width: width,
    child: MonniBillRow(cards: cards),
  ),
);

Rect _rect(WidgetTester tester, String name) =>
    tester.getRect(find.byKey(ValueKey(name)));

void main() {
  testWidgets('three 108 px columns, 11 px apart, as tall as the tallest', (
    tester,
  ) async {
    await _pump(tester, [
      _card('Luz'),
      _card('Medicina prepagada con odontología'),
      _card('Gas'),
    ]);

    expect(tester.takeException(), isNull);
    final a = _rect(tester, 'Luz');
    final b = _rect(tester, 'Medicina prepagada con odontología');
    final c = _rect(tester, 'Gas');
    for (final rect in [a, b, c]) {
      expect(rect.width, closeTo(108, 0.01));
      expect(rect.top, a.top);
    }
    expect(b.left - a.right, closeTo(11, 0.01));
    expect(c.left - b.right, closeTo(11, 0.01));
    // The long name takes two lines; the short ones grow to match.
    expect(a.height, b.height);
    expect(c.height, b.height);
    final shortName = tester.getSize(find.text('Luz')).height;
    final longName = tester
        .getSize(find.text('Medicina prepagada con odontología'))
        .height;
    expect(longName, greaterThan(shortName));
  });

  testWidgets('one card keeps the width of a slot', (tester) async {
    await _pump(tester, [_card('Arriendo')]);

    expect(_rect(tester, 'Arriendo').width, closeTo(108, 0.01));
    expect(
      tester.getSize(find.byType(MonniBillRow)).height,
      _rect(tester, 'Arriendo').height,
    );
  });

  testWidgets('each card gets its own taps', (tester) async {
    final taps = <String>[];
    await _pump(tester, [
      _card('Arriendo', onTap: () => taps.add('Arriendo')),
      _card('Energía', onTap: () => taps.add('Energía')),
    ]);

    await tester.tap(find.text('Energía'));
    await tester.tap(find.text('Arriendo'));
    expect(taps, ['Energía', 'Arriendo']);
  });

  testWidgets('a narrow width puts one card per line, full width', (
    tester,
  ) async {
    await _pump(tester, [_card('Arriendo'), _card('Energía')], width: 276);

    final a = _rect(tester, 'Arriendo');
    final b = _rect(tester, 'Energía');
    expect(a.width, 276);
    expect(b.top - a.bottom, closeTo(10, 0.01));
  });

  testWidgets('large text puts one card per line, without overflow', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(tester, [_card('Arriendo'), _card('Energía')]);

    expect(tester.takeException(), isNull);
    final a = _rect(tester, 'Arriendo');
    expect(a.width, 346);
    expect(_rect(tester, 'Energía').top, greaterThan(a.bottom));
  });

  testWidgets('just under large text the row stays', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(tester, [_card('Arriendo'), _card('Energía')]);

    expect(_rect(tester, 'Arriendo').width, closeTo(108, 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('more cards than slots: only the first ones', (tester) async {
    await pumpThemed(
      tester,
      SizedBox(
        width: 346,
        child: MonniBillRow(
          slots: 2,
          cards: [_card('Luz'), _card('Gas'), _card('Agua')],
        ),
      ),
    );

    expect(find.text('Agua'), findsNothing);
    expect(_rect(tester, 'Luz').width, closeTo((346 - 11) / 2, 0.01));
  });
}
