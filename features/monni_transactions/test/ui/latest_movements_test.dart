import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/test_database.dart';

final _l10n = lookupAppLocalizations(const Locale('es'));
const _money = MoneyFormat();

/// Wednesday, November 4, 2026.
final _today = LocalDate(2026, 11, 4);

final class _Harness {
  _Harness(this.categories, this.transactions);

  final DriftCategoryRepository categories;
  final DriftTransactionRepository transactions;

  /// The last value [LatestMovements] passed to its header.
  bool? hasMovements;

  Future<Category> category(WidgetTester tester, String name) async {
    final all = (await tester.runAsync(
      () async => [
        ...await categories.watchCategories(EntryKind.expense).first,
        ...await categories.watchCategories(EntryKind.income).first,
      ],
    ))!;
    return all.firstWhere((c) => c.name == name);
  }

  Future<Transaction> add(
    WidgetTester tester, {
    required String category,
    required int pesos,
    required LocalDate date,
    String? note,
  }) async {
    final found = await this.category(tester, category);
    return (await tester.runAsync(
      () => transactions.create(
        TransactionInput(
          kind: found.kind,
          amount: Money(pesos),
          categoryId: found.id,
          date: date,
          note: note,
        ),
      ),
    ))!;
  }
}

Future<_Harness> _pump(
  WidgetTester tester, {
  Future<void> Function(_Harness harness)? seed,
  double width = 346,
  ValueChanged<String>? onOpenRoute,
}) async {
  final db = openTestDatabase();
  final categories = DriftCategoryRepository(db);
  await tester.runAsync(() => DefaultCategoriesSeeder(db).seedIfEmpty(_l10n));
  final harness = _Harness(
    categories,
    DriftTransactionRepository(
      db,
      categories: categories,
      now: steppingClock(),
    ),
  );
  await seed?.call(harness);
  await tester.pumpWidget(
    MaterialApp(
      theme: MonniTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: Center(
            child: SizedBox(
              width: width,
              child: LatestMovements(
                transactions: harness.transactions,
                categories: categories,
                onOpenRoute: onOpenRoute,
                today: () => _today,
                header: ({required hasMovements}) {
                  harness.hasMovements = hasMovements;
                  return const Text('Header');
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await _settle(tester);
  return harness;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
}

List<(String, String, String)> _rows(WidgetTester tester) => [
  for (final r in tester.widgetList<MonniMovementRow>(
    find.byType(MonniMovementRow),
  ))
    (r.title, r.subtitle, r.amount),
];

void main() {
  testWidgets('the 4 newest of any month, with the day in the subtitle', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      seed: (h) async {
        await h.add(
          tester,
          category: 'Salud',
          pesos: 1000,
          date: LocalDate(2026, 10, 20),
        );
        await h.add(
          tester,
          category: 'Mercado',
          pesos: 185400,
          date: _today,
          note: 'Mercado de la semana',
        );
        await h.add(tester, category: 'Salario', pesos: 3800000, date: _today);
        await h.add(
          tester,
          category: 'Comida',
          pesos: 18200,
          date: LocalDate(2026, 11, 3),
        );
        await h.add(
          tester,
          category: 'Internet',
          pesos: 89900,
          date: LocalDate(2026, 10, 31),
        );
      },
    );

    expect(_rows(tester), [
      ('Salario', 'Ingreso · Hoy', _money.formatSigned(const Money(3800000))),
      (
        'Mercado de la semana',
        'Mercado · Hoy',
        _money.formatSigned(const Money(-185400)),
      ),
      ('Comida', 'Gasto · Ayer', _money.formatSigned(const Money(-18200))),
      (
        'Internet',
        'Gasto · 31 de octubre',
        _money.formatSigned(const Money(-89900)),
      ),
    ]);
    expect(
      tester
          .widgetList<MonniMovementRow>(find.byType(MonniMovementRow))
          .map((r) => r.spacing)
          .toSet(),
      {MonniMovementRowSpacing.list},
    );
    expect(harness.hasMovements, isTrue);
    expect(find.byType(MonniEmptyState), findsNothing);
  });

  testWidgets('no movements: the empty state and a header without them', (
    tester,
  ) async {
    final harness = await _pump(tester);

    final empty = tester.widget<MonniEmptyState>(find.byType(MonniEmptyState));
    expect(empty.title, 'Aún no hay movimientos');
    expect(
      empty.description,
      'Usa el botón Registrar para agregar el primero.',
    );
    expect(empty.actionLabel, isNull);
    expect(harness.hasMovements, isFalse);
    expect(find.text('Header'), findsOneWidget);
  });

  testWidgets('a new movement appears and the header learns it', (
    tester,
  ) async {
    final harness = await _pump(tester);

    await harness.add(tester, category: 'Mercado', pesos: 1000, date: _today);
    await _settle(tester);

    expect(_rows(tester), hasLength(1));
    expect(harness.hasMovements, isTrue);
  });

  testWidgets('an archived category still names its movements', (tester) async {
    final harness = await _pump(
      tester,
      seed: (h) => h.add(tester, category: 'Hogar', pesos: 50000, date: _today),
    );
    final home = await harness.category(tester, 'Hogar');

    await tester.runAsync(() => harness.categories.archive(home.id));
    await _settle(tester);

    expect(_rows(tester).single.$1, 'Hogar');
  });

  testWidgets('a long note and a long amount fit without overflow', (
    tester,
  ) async {
    await _pump(
      tester,
      width: 300,
      seed: (h) => h.add(
        tester,
        category: 'Otros gastos',
        pesos: 999999999999,
        date: _today,
        note: 'Una nota muy larga ' * 7,
      ),
    );

    expect(tester.takeException(), isNull);
    expect(_rows(tester), hasLength(1));
  });

  testWidgets('tapping a movement opens its edit route', (tester) async {
    final opened = <String>[];
    late Transaction coffee;
    await _pump(
      tester,
      seed: (h) async => coffee = await h.add(
        tester,
        category: 'Comida',
        pesos: 18200,
        date: _today,
      ),
      onOpenRoute: opened.add,
    );

    await tester.tap(find.byType(MonniMovementRow));
    await tester.pumpAndSettle();

    expect(opened, ['/transactions/${coffee.id}/edit']);
  });
}
