import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';
import '../support/wcag.dart';

const _segments = [
  MonniSegment(
    label: 'Gasto',
    glyph: MonniIconGlyph.arrowUp,
    tone: MonniSegmentTone.expense,
  ),
  MonniSegment(
    label: 'Ingreso',
    glyph: MonniIconGlyph.arrowDown,
    tone: MonniSegmentTone.income,
  ),
];

Future<void> _pump(
  WidgetTester tester, {
  required int selected,
  ValueChanged<int>? onChanged,
  bool readOnly = false,
}) => pumpThemed(
  tester,
  SizedBox(
    width: 346,
    child: MonniSegmentedControl(
      segments: _segments,
      selectedIndex: selected,
      onChanged: readOnly ? null : onChanged ?? (_) {},
    ),
  ),
);

Color? _labelColor(WidgetTester tester, String label) =>
    tester.widget<Text>(find.text(label)).style!.color;

void main() {
  testWidgets('reports the tapped index', (tester) async {
    final taps = <int>[];
    await _pump(tester, selected: 0, onChanged: taps.add);

    await tester.tap(find.text('Ingreso'));
    await tester.tap(find.text('Gasto'));

    expect(taps, [1, 0]);
  });

  testWidgets('expense selected is red, the other segment gray', (
    tester,
  ) async {
    await _pump(tester, selected: 0);

    const colors = MonniColors.light;
    expect(_labelColor(tester, 'Gasto'), colors.status.dangerText);
    expect(_labelColor(tester, 'Ingreso'), colors.text.secondary);
    expect(
      tester.getSemantics(find.text('Gasto')),
      isSemantics(label: 'Gasto', isSelected: true, isButton: true),
    );
    expect(
      tester.getSemantics(find.text('Ingreso')),
      isSemantics(label: 'Ingreso', isSelected: false),
    );
  });

  testWidgets('income selected is green', (tester) async {
    await _pump(tester, selected: 1);

    expect(_labelColor(tester, 'Ingreso'), MonniColors.light.status.income);
    expect(_labelColor(tester, 'Gasto'), MonniColors.light.text.secondary);
  });

  test('labels reach 4.5:1 on their backgrounds', () {
    const colors = MonniColors.light;
    expect(
      contrastRatio(colors.status.dangerText, colors.bg.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrastRatio(colors.status.income, colors.bg.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrastRatio(colors.text.secondary, colors.bg.sunken),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('segments are 42 px tall and labels at least 11 px', (
    tester,
  ) async {
    await _pump(tester, selected: 0);

    expect(tester.getSize(find.byType(AnimatedContainer).first).height, 42);
    for (final label in ['Gasto', 'Ingreso']) {
      expect(
        tester.widget<Text>(find.text(label)).style!.fontSize,
        greaterThanOrEqualTo(11),
      );
    }
  });

  testWidgets('read-only: looks the same, ignores taps, reads as disabled', (
    tester,
  ) async {
    await _pump(tester, selected: 0, readOnly: true);

    await tester.tap(find.text('Ingreso'));
    await tester.pump();

    expect(_labelColor(tester, 'Gasto'), MonniColors.light.status.dangerText);
    expect(_labelColor(tester, 'Ingreso'), MonniColors.light.text.secondary);
    expect(
      tester.getSemantics(find.text('Gasto')),
      isSemantics(
        label: 'Gasto',
        isSelected: true,
        hasEnabledState: true,
        isEnabled: false,
      ),
    );
    expect(
      tester.getSemantics(find.text('Ingreso')),
      isSemantics(label: 'Ingreso', hasEnabledState: true, isEnabled: false),
    );
  });

  testWidgets('interactive segments read as enabled', (tester) async {
    await _pump(tester, selected: 0);

    expect(
      tester.getSemantics(find.text('Ingreso')),
      isSemantics(label: 'Ingreso', hasEnabledState: true, isEnabled: true),
    );
  });
}
