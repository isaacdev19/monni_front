import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_categories/monni_categories.dart';

Category _category(String id, String name, CategoryIcon icon) => Category(
  id: id,
  name: name,
  kind: EntryKind.expense,
  icon: icon,
  sortOrder: 0,
  isArchived: false,
  isDeleted: false,
);

final _home = _category('home', 'Hogar', CategoryIcon.house);
final _food = _category('food', 'Mercado', CategoryIcon.cart);

/// Pumps a button that opens the sheet and keeps what it returns.
Future<List<Category?>> _open(WidgetTester tester, {String? selectedId}) async {
  final picked = <Category?>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: MonniTheme.light(),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => picked.add(
              await showCategorySheet(
                context,
                title: 'Elige una categoría',
                categories: [_home, _food],
                selectedId: selectedId,
              ),
            ),
            child: const Text('Abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Abrir'));
  await tester.pumpAndSettle();
  return picked;
}

void main() {
  testWidgets('shows the title and every category, the selected one marked', (
    tester,
  ) async {
    await _open(tester, selectedId: 'food');

    expect(find.text('Elige una categoría'), findsOneWidget);
    final options = tester
        .widgetList<MonniCategoryOption>(find.byType(MonniCategoryOption))
        .toList();
    expect(options.map((o) => o.label), ['Hogar', 'Mercado']);
    expect(options.map((o) => o.selected), [false, true]);
    expect(options.first.glyph, CategoryIcon.house.glyph);
    expect(options.first.tone, CategoryIcon.house.tone);
  });

  testWidgets('a tap returns that category and closes the sheet', (
    tester,
  ) async {
    final picked = await _open(tester);

    await tester.tap(find.text('Hogar'));
    await tester.pumpAndSettle();

    expect(picked, [_home]);
    expect(find.text('Elige una categoría'), findsNothing);
  });

  testWidgets('closing without a tap returns null', (tester) async {
    final picked = await _open(tester);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(picked, [null]);
  });
}
