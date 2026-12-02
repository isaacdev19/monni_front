import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump.dart';

Future<void> _pump(
  WidgetTester tester,
  double value, {
  MonniProgressTone tone = MonniProgressTone.ok,
}) => pumpThemed(
  tester,
  SizedBox(
    width: 300,
    child: MonniProgressBar(value: value, tone: tone),
  ),
);

/// The colored part: the decorated box inside the fraction.
Finder get _fill => find.descendant(
  of: find.byType(FractionallySizedBox),
  matching: find.byType(DecoratedBox),
);

void main() {
  const colors = MonniColors.light;

  for (final (value, width) in [(0.0, 0.0), (0.5, 150.0), (1.0, 300.0)]) {
    testWidgets('fills $value of the width', (tester) async {
      await _pump(tester, value);

      expect(tester.getSize(_fill).width, closeTo(width, 0.5));
      expect(
        tester.getSize(find.byType(MonniProgressBar)),
        const Size(300, MonniProgressBar.height),
      );
    });
  }

  testWidgets('above 1 it is just full', (tester) async {
    await _pump(tester, 1.4);

    expect(tester.getSize(_fill).width, closeTo(300, 0.5));
  });

  for (final (tone, color) in [
    (MonniProgressTone.ok, colors.status.ok),
    (MonniProgressTone.warn, colors.status.warn),
    (MonniProgressTone.over, colors.status.over),
  ]) {
    testWidgets('${tone.name} fill color on the track', (tester) async {
      await _pump(tester, 0.6, tone: tone);

      final fill = tester.widget<DecoratedBox>(_fill);
      expect((fill.decoration as BoxDecoration).color, color);
      final track = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(MonniProgressBar),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((track.decoration as BoxDecoration).color, colors.bg.track);
    });
  }

  testWidgets('is decorative for screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, 0.5);

    expect(
      find.descendant(
        of: find.byType(MonniProgressBar),
        matching: find.byType(ExcludeSemantics),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });
}
