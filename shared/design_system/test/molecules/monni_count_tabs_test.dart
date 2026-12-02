import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';
import '../support/wcag.dart';

const _colors = MonniColors.light;

Future<List<int>> _pump(
  WidgetTester tester, {
  int pending = 4,
  int paid = 0,
  int selected = 0,
  double width = 346,
}) async {
  final taps = <int>[];
  await pumpThemed(
    tester,
    SizedBox(
      width: width,
      child: MonniCountTabs(
        tabs: [
          MonniCountTab(label: 'Pendientes', count: pending),
          MonniCountTab(label: 'Pagados', count: paid),
        ],
        selectedIndex: selected,
        onChanged: taps.add,
      ),
    ),
  );
  return taps;
}

BoxDecoration _counterOf(WidgetTester tester, String count) =>
    tester
            .widget<Container>(
              find
                  .ancestor(
                    of: find.text(count),
                    matching: find.byType(Container),
                  )
                  .first,
            )
            .decoration!
        as BoxDecoration;

void main() {
  testWidgets('selected tab: white, dark label, green counter; the other '
      'gray, with a gray counter for 0', (tester) async {
    // The test font is wider than Inter: give it room for one line.
    await _pump(tester, width: 420);

    expect(
      tester.widget<Text>(find.text('Pendientes')).style!.color,
      _colors.text.primary,
    );
    expect(
      tester.widget<Text>(find.text('Pagados')).style!.color,
      _colors.text.secondary,
    );
    expect(_counterOf(tester, '4').color, _colors.brand.green);
    expect(
      tester.widget<Text>(find.text('4')).style!.color,
      _colors.text.inverse,
    );
    expect(_counterOf(tester, '0').color, _colors.bg.badge);
    expect(
      tester.widget<Text>(find.text('0')).style!.color,
      _colors.text.secondary,
    );
    expect(
      tester.getSize(find.byType(MonniCountTabs)).height,
      MonniCountTabs.tabHeight + 10,
    );
  });

  testWidgets('both counters read well on their fills', (tester) async {
    expect(
      contrastRatio(_colors.text.inverse, _colors.brand.green),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrastRatio(_colors.text.secondary, _colors.bg.badge),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('tapping a tab answers its index', (tester) async {
    final taps = await _pump(tester);

    await tester.tap(find.text('Pagados'));
    await tester.tap(find.text('Pendientes'));
    expect(taps, [1, 0]);
  });

  testWidgets('from 100 on the counter shows «99+»; screen readers hear the '
      'real count', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, pending: 99, paid: 120, selected: 1);

    expect(find.text('99'), findsOneWidget);
    expect(find.text('99+'), findsOneWidget);
    expect(find.text('120'), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Pagados, 120')),
      isSemantics(
        label: 'Pagados, 120',
        isButton: true,
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );
    expect(find.bySemanticsLabel('Pendientes, 99'), findsOneWidget);
    handle.dispose();
  });

  test('countText', () {
    expect(MonniCountTabs.countText(0), '0');
    expect(MonniCountTabs.countText(99), '99');
    expect(MonniCountTabs.countText(100), '99+');
  });

  testWidgets('fits at 200 % on a 320 px phone with «99+»', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pump(tester, pending: 150, paid: 150, width: 276);

    expect(tester.takeException(), isNull);
  });
}
