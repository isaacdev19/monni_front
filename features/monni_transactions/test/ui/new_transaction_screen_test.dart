import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/monni_transactions.dart';

final _l10n = lookupAppLocalizations(const Locale('es'));
final _today = LocalDate(2026, 11, 4);

final class _Harness {
  _Harness(this.db, this.categories, this.transactions);

  final MonniDatabase db;
  final DriftCategoryRepository categories;
  final TransactionRepository transactions;
  int saved = 0;

  /// Drift streams need real timers: read them outside the fake clock.
  Future<List<Transaction>> month(WidgetTester tester) async => (await tester
      .runAsync(() => transactions.watchMonth(YearMonth(2026, 11)).first))!;

  Future<Category> firstExpenseCategory(WidgetTester tester) async =>
      (await tester.runAsync(
        () => categories.watchCategories(EntryKind.expense).first,
      ))!.first;
}

/// Repository that fails every save with [error].
final class _FailingRepository implements TransactionRepository {
  _FailingRepository(this.error);

  final Exception error;
  int calls = 0;

  @override
  Future<Transaction> create(TransactionInput input) async {
    calls++;
    throw error;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_Harness> _pump(
  WidgetTester tester, {
  TransactionRepository? transactions,
  bool seed = true,
}) async {
  tester.view
    ..physicalSize = const Size(390, 1100)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = MonniDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
  addTearDown(db.close);
  final categories = DriftCategoryRepository(db);
  if (seed) await DefaultCategoriesSeeder(db).seedIfEmpty(_l10n);
  final harness = _Harness(
    db,
    categories,
    transactions ?? DriftTransactionRepository(db, categories: categories),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: MonniTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: NewTransactionScreen(
        transactions: harness.transactions,
        categories: categories,
        onSaved: () => harness.saved++,
        today: () => _today,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return harness;
}

Finder _option(String name) => find.widgetWithText(MonniCategoryOption, name);

bool _isSelected(WidgetTester tester, String name) =>
    tester.widget<MonniCategoryOption>(_option(name)).selected;

bool _saveEnabled(WidgetTester tester) =>
    tester
        .widget<MonniPrimaryButton>(find.byType(MonniPrimaryButton))
        .onPressed !=
    null;

Future<void> _typeAmount(WidgetTester tester, String digits) async {
  await tester.enterText(
    find.descendant(
      of: find.byType(MonniAmountInput),
      matching: find.byType(TextField),
    ),
    digits,
  );
  await tester.pump();
}

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.byType(MonniPrimaryButton));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('starts with the Figma texts, Gasto selected and save off', (
    tester,
  ) async {
    await _pump(tester);

    for (final text in [
      'Nueva transacción',
      'Registrar',
      'Gasto',
      'Ingreso',
      'Monto',
      r'$',
      'Categoría',
      'Ver más',
      'Tipo de gasto',
      'Variable',
      'Fecha',
      'Hoy, 4 de noviembre',
      'Nota',
      'Guardar transacción',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(
      tester
          .widget<MonniSegmentedControl>(find.byType(MonniSegmentedControl))
          .selectedIndex,
      0,
    );
    expect(find.byType(MonniCategoryOption), findsNWidgets(4));
    for (final name in ['Mercado', 'Comida', 'Transporte', 'Hogar']) {
      expect(_isSelected(tester, name), isFalse, reason: name);
    }
    expect(_saveEnabled(tester), isFalse);
  });

  testWidgets('Ingreso lists income categories, hides the fixed row and '
      'clears the selection', (tester) async {
    await _pump(tester);
    await tester.tap(_option('Mercado'));
    await tester.pump();

    await tester.tap(find.text('Ingreso'));
    await tester.pumpAndSettle();

    expect(find.byType(MonniCategoryOption), findsNWidgets(3));
    for (final name in ['Salario', 'Trabajo independiente', 'Otros ingresos']) {
      expect(_isSelected(tester, name), isFalse, reason: name);
    }
    expect(find.text('Tipo de gasto'), findsNothing);
    expect(find.byType(MonniSwitch), findsNothing);

    await tester.tap(find.text('Gasto'));
    await tester.pumpAndSettle();
    expect(_isSelected(tester, 'Mercado'), isFalse);
  });

  testWidgets('tapping a category selects it', (tester) async {
    await _pump(tester);

    await tester.tap(_option('Comida'));
    await tester.pump();

    expect(_isSelected(tester, 'Comida'), isTrue);
    expect(_isSelected(tester, 'Mercado'), isFalse);
  });

  testWidgets('Ver más opens every category; picking the sixth puts it in '
      'the fourth tile', (tester) async {
    await _pump(tester);

    await tester.tap(find.text('Ver más'));
    await tester.pumpAndSettle();
    expect(find.text('Categorías'), findsOneWidget);
    final sheet = find.byType(MonniBottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.byType(MonniCategoryOption)),
      findsNWidgets(9),
    );

    await tester.tap(
      find.descendant(of: sheet, matching: find.text('Internet y celular')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MonniBottomSheet), findsNothing);
    final tiles = tester
        .widgetList<MonniCategoryOption>(find.byType(MonniCategoryOption))
        .map((o) => (o.label, o.selected))
        .toList();
    expect(tiles, [
      ('Mercado', false),
      ('Comida', false),
      ('Transporte', false),
      ('Internet y celular', true),
    ]);
  });

  testWidgets('save turns on only with an amount and a category', (
    tester,
  ) async {
    await _pump(tester);

    await _typeAmount(tester, '45000');
    expect(find.text('45.000'), findsOneWidget);
    expect(_saveEnabled(tester), isFalse);

    await tester.tap(_option('Mercado'));
    await tester.pump();
    expect(_saveEnabled(tester), isTrue);

    await _typeAmount(tester, '0');
    expect(_saveEnabled(tester), isFalse);
  });

  testWidgets('saving creates the transaction with the form values', (
    tester,
  ) async {
    final harness = await _pump(tester);

    await _typeAmount(tester, '185400');
    await tester.tap(_option('Mercado'));
    await tester.tap(find.byType(MonniSwitch));
    await tester.pump();
    expect(find.text('Fijo'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(MonniNoteField),
        matching: find.byType(TextField),
      ),
      '  Mercado de la semana  ',
    );
    await _save(tester);

    final saved = await harness.month(tester);
    expect(saved, hasLength(1));
    final transaction = saved.single;
    final market = await harness.firstExpenseCategory(tester);
    expect(transaction.kind, EntryKind.expense);
    expect(transaction.amount, const Money(185400));
    expect(transaction.categoryId, market.id);
    expect(transaction.date, _today);
    expect(transaction.note, 'Mercado de la semana');
    expect(transaction.isFixed, isTrue);
    expect(harness.saved, 1);
  });

  testWidgets('saves an income with isFixed false', (tester) async {
    final harness = await _pump(tester);

    await tester.tap(find.text('Ingreso'));
    await tester.pumpAndSettle();
    await _typeAmount(tester, '3800000');
    await tester.tap(_option('Salario'));
    await tester.pump();
    await _save(tester);

    final transaction = (await harness.month(tester)).single;
    expect(transaction.kind, EntryKind.income);
    expect(transaction.amount, const Money(3800000));
    expect(transaction.isFixed, isFalse);
    expect(transaction.note, isNull);
  });

  testWidgets('a double tap saves once', (tester) async {
    final harness = await _pump(tester);
    await _typeAmount(tester, '45000');
    await tester.tap(_option('Comida'));
    await tester.pump();

    await tester.tap(find.byType(MonniPrimaryButton));
    await tester.tap(find.byType(MonniPrimaryButton), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(await harness.month(tester), hasLength(1));
    expect(harness.saved, 1);
  });

  testWidgets('after saving, the month summary includes it', (tester) async {
    final harness = await _pump(tester);
    Future<MonthSummary> summary() async => (await tester.runAsync(
      () => harness.transactions.watchMonthSummary(YearMonth(2026, 11)).first,
    ))!;
    expect(await summary(), MonthSummary.empty);

    await _typeAmount(tester, '34500');
    await tester.tap(_option('Transporte'));
    await tester.pump();
    await _save(tester);

    final after = await summary();
    expect(after.expenses, const Money(34500));
    expect(after.available, const Money(-34500));
  });

  testWidgets('a failed save shows a snackbar and keeps the form', (
    tester,
  ) async {
    final failing = _FailingRepository(Exception('disk full'));
    final harness = await _pump(tester, transactions: failing);

    await _typeAmount(tester, '45000');
    await tester.tap(_option('Mercado'));
    await tester.pump();
    await _save(tester);

    expect(failing.calls, 1);
    expect(
      find.text('No se pudo guardar. Inténtalo de nuevo.'),
      findsOneWidget,
    );
    expect(find.text('45.000'), findsOneWidget);
    expect(_isSelected(tester, 'Mercado'), isTrue);
    expect(_saveEnabled(tester), isTrue);
    expect(harness.saved, 0);
  });

  testWidgets('a category that became unavailable is dropped with a message', (
    tester,
  ) async {
    final failing = _FailingRepository(const TransactionCategoryArchived('x'));
    await _pump(tester, transactions: failing);

    await _typeAmount(tester, '45000');
    await tester.tap(_option('Mercado'));
    await tester.pump();
    await _save(tester);

    expect(
      find.text('Esa categoría ya no está disponible. Elige otra.'),
      findsOneWidget,
    );
    expect(_isSelected(tester, 'Mercado'), isFalse);
    expect(_saveEnabled(tester), isFalse);
  });

  testWidgets('archiving the chosen category elsewhere unselects it', (
    tester,
  ) async {
    final harness = await _pump(tester);
    await _typeAmount(tester, '45000');
    await tester.tap(_option('Mercado'));
    await tester.pump();
    final market = await harness.firstExpenseCategory(tester);

    await tester.runAsync(() => harness.categories.archive(market.id));
    await tester.pumpAndSettle();

    expect(_option('Mercado'), findsNothing);
    expect(_saveEnabled(tester), isFalse);
  });

  testWidgets('with no categories of the kind it says so and save stays off', (
    tester,
  ) async {
    await _pump(tester, seed: false);

    await _typeAmount(tester, '45000');

    expect(find.text('No tienes categorías de gasto.'), findsOneWidget);
    expect(find.byType(MonniCategoryOption), findsNothing);
    expect(find.text('Ver más'), findsNothing);
    expect(_saveEnabled(tester), isFalse);
  });
}
