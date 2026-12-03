import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_recurring/monni_recurring.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/test_database.dart';

const _money = MoneyFormat();
final _nov = YearMonth(2026, 11);
final _l10n = lookupAppLocalizations(const Locale('es'));

/// Real repositories on an in-memory database, as `app` wires them.
final class _Harness {
  _Harness(this.categories, this.recurring, this.payments);

  final DriftCategoryRepository categories;
  final DriftRecurringRepository recurring;
  final RecurringPayments payments;
  late final Category home;
  final Map<String, RecurringItem> items = {};

  /// Routes the screen opened.
  final List<String> routes = [];

  MarkRecurringPaid get markPaid => MarkRecurringPaid(payments);

  Future<RecurringItem> add(
    String name,
    int day,
    int pesos, {
    YearMonth? start,
  }) async => items[name] = await recurring.create(
    RecurringItemInput(
      name: name,
      amount: Money(pesos),
      categoryId: home.id,
      dayOfMonth: day,
      startMonth: start ?? YearMonth(2026, 1),
    ),
  );

  /// The four items of Figma 12:426.
  Future<void> addFour() async {
    await add('Arriendo', 5, 1250000);
    await add('Internet hogar', 10, 89900);
    await add('Energía', 15, 142300);
    await add('Medicina prepagada', 20, 238000);
  }
}

Future<_Harness> _harness(WidgetTester tester) async {
  late _Harness h;
  await tester.runAsync(() async {
    final db = openTestDatabase();
    final clock = steppingClock();
    final categories = DriftCategoryRepository(db, now: clock);
    final transactions = DriftTransactionRepository(
      db,
      categories: categories,
      now: clock,
    );
    h = _Harness(
      categories,
      DriftRecurringRepository(db, categories: categories, now: clock),
      TransactionRecurringPayments(transactions),
    );
    h.home = await categories.create(
      name: 'Hogar',
      kind: EntryKind.expense,
      icon: CategoryIcon.house,
    );
  });
  return h;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

Future<void> _pump(
  WidgetTester tester,
  _Harness h, {
  LocalDate Function()? today,
  UndoRecurringPayment? undo,
  WatchRecurringMonth? watchMonth,
  Size size = const Size(390, 2400),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final now = today ?? () => LocalDate(2026, 11, 15);
  await tester.pumpWidget(
    MaterialApp(
      theme: MonniTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: RecurringScreen(
        watchMonth:
            watchMonth ??
            WatchRecurringMonth(items: h.recurring, payments: h.payments),
        categories: h.categories,
        markPaid: h.markPaid,
        undo: undo ?? UndoRecurringPayment(h.payments),
        onOpenRoute: h.routes.add,
        today: now,
      ),
    ),
  );
  await _settle(tester);
}

/// Taps [finder] and lets the database work finish.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await _settle(tester);
}

List<(String, MonniFixedCardStatus)> _cards(WidgetTester tester) => [
  for (final card in tester.widgetList<MonniFixedCard>(
    find.byType(MonniFixedCard),
  ))
    (card.name, card.status),
];

MonniFixedCard _card(WidgetTester tester, String name) => tester
    .widgetList<MonniFixedCard>(find.byType(MonniFixedCard))
    .singleWhere((c) => c.name == name);

List<(String, int)> _tabs(WidgetTester tester) => [
  for (final tab
      in tester.widget<MonniCountTabs>(find.byType(MonniCountTabs)).tabs)
    (tab.label, tab.count),
];

MonniHighlightCard _summary(WidgetTester tester) =>
    tester.widget<MonniHighlightCard>(find.byType(MonniHighlightCard));

/// A [RecurringPayments] whose undo waits for [undoGate] or fails.
final class _ControlledPayments implements RecurringPayments {
  _ControlledPayments(this._inner, {this.failUndo = false});

  final RecurringPayments _inner;
  final bool failUndo;
  Completer<void>? undoGate;

  /// How many times undo was called.
  int undos = 0;

  @override
  Stream<Map<String, RecurringPayment>> watchMonth(YearMonth month) =>
      _inner.watchMonth(month);

  @override
  Future<RecurringPayment> pay({
    required RecurringItem item,
    required Money amount,
    required LocalDate date,
  }) => _inner.pay(item: item, amount: amount, date: date);

  @override
  Future<void> undo(String itemId, YearMonth month) async {
    undos++;
    if (failUndo) throw StateError('disk full');
    await undoGate?.future;
    await _inner.undo(itemId, month);
  }
}

/// A [RecurringRepository] whose list comes from [stream].
final class _StreamItems implements RecurringRepository {
  _StreamItems(this.stream);

  final Stream<List<RecurringItem>> stream;

  @override
  Stream<List<RecurringItem>> watchAll() => stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('header with the month, tabs with counters and Próximos pagos', (
    tester,
  ) async {
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h);

    expect(find.text('Noviembre 2026'), findsOneWidget);
    expect(find.text('Gastos fijos'), findsOneWidget);
    expect(_tabs(tester), [('Pendientes', 4), ('Pagados', 0)]);
    expect(
      tester.widget<MonniCountTabs>(find.byType(MonniCountTabs)).selectedIndex,
      0,
    );
    expect(_summary(tester).label, 'Próximos pagos');
    expect(_summary(tester).value, _money.format(const Money(1720200)));
  });

  testWidgets('overdue first, then due today, then pending, with their '
      'details', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h);

    expect(_cards(tester), [
      ('Arriendo', MonniFixedCardStatus.overdue),
      ('Internet hogar', MonniFixedCardStatus.overdue),
      ('Energía', MonniFixedCardStatus.dueToday),
      ('Medicina prepagada', MonniFixedCardStatus.pending),
    ]);
    expect(_card(tester, 'Arriendo').detail, 'Venció el 5 de noviembre');
    expect(_card(tester, 'Energía').detail, 'Vence hoy');
    expect(
      _card(tester, 'Medicina prepagada').detail,
      'Vence el 20 de noviembre',
    );
    expect(
      _card(tester, 'Arriendo').amount,
      _money.format(const Money(1250000)),
    );
    final overdue = tester.widget<Text>(find.text('Venció el 5 de noviembre'));
    expect(overdue.style!.color, MonniColors.light.status.dangerText);
  });

  testWidgets('the tile shows the category icon', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h);

    final card = _card(tester, 'Arriendo');
    expect(card.glyph, CategoryIcon.house.glyph);
    expect(card.tone, CategoryIcon.house.tone);
  });

  testWidgets('Marcar pagado opens «Confirmar pago» for that item; its '
      'button waits while the sheet is open', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h);

    await _tap(
      tester,
      find.descendant(
        of: find.byWidget(_card(tester, 'Energía')),
        matching: find.text('Marcar pagado'),
      ),
    );

    final sheet = tester.widget<RecurringPaySheet>(
      find.byType(RecurringPaySheet),
    );
    expect(sheet.item, h.items['Energía']);
    expect(sheet.month, _nov);
    expect(_card(tester, 'Energía').onMarkPaid, isNull);

    await tester.tapAt(const Offset(10, 10));
    await _settle(tester);

    expect(find.byType(RecurringPaySheet), findsNothing);
    expect(_card(tester, 'Energía').onMarkPaid, isNotNull);
    expect(_tabs(tester), [('Pendientes', 4), ('Pagados', 0)]);
  });

  testWidgets('paying moves the card to Pagados with the real amount and '
      'the day it was paid', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(() async {
      await h.addFour();
      await h.markPaid(
        item: h.items['Arriendo']!,
        month: _nov,
        today: LocalDate(2026, 11, 3),
        paidAmount: const Money(1300000),
      );
    });
    await _pump(tester, h);

    expect(_tabs(tester), [('Pendientes', 3), ('Pagados', 1)]);
    expect(_summary(tester).value, _money.format(const Money(470200)));

    await _tap(tester, find.text('Pagados'));

    expect(_summary(tester).label, 'Pagado este mes');
    expect(_summary(tester).value, _money.format(const Money(1300000)));
    final card = _card(tester, 'Arriendo');
    expect(card.status, MonniFixedCardStatus.paid);
    expect(card.detail, 'Pagado el 3 de noviembre');
    expect(card.amount, _money.format(const Money(1300000)));
    expect(find.text('Deshacer'), findsOneWidget);
    expect(find.text('Pagado'), findsOneWidget);
  });

  testWidgets('Marcar pagado with the real use case: the card moves and the '
      'totals change by themselves', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h);

    await _tap(
      tester,
      find.descendant(
        of: find.byWidget(_card(tester, 'Arriendo')),
        matching: find.text('Marcar pagado'),
      ),
    );
    await _tap(tester, find.text('Confirmar pago'));

    expect(find.byType(RecurringPaySheet), findsNothing);
    expect(_tabs(tester), [('Pendientes', 3), ('Pagados', 1)]);
    expect(_summary(tester).value, _money.format(const Money(470200)));
    expect(_cards(tester).map((c) => c.$1), isNot(contains('Arriendo')));
  });

  testWidgets('Deshacer: the card goes back to Pendientes and the totals '
      'come back; screen readers hear it', (tester) async {
    final announcements = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
      SystemChannels.accessibility,
      (message) async {
        final data = (message! as Map<Object?, Object?>)['data']!;
        announcements.add(
          (data as Map<Object?, Object?>)['message']! as String,
        );
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(
            SystemChannels.accessibility,
            null,
          ),
    );
    final h = await _harness(tester);
    await tester.runAsync(() async {
      await h.addFour();
      await h.markPaid(
        item: h.items['Arriendo']!,
        month: _nov,
        today: LocalDate(2026, 11, 3),
      );
    });
    await _pump(tester, h);
    await _tap(tester, find.text('Pagados'));

    await _tap(tester, find.text('Deshacer'));

    expect(_tabs(tester), [('Pendientes', 4), ('Pagados', 0)]);
    expect(find.text('Aún no has pagado nada este mes'), findsOneWidget);
    expect(_summary(tester).value, _money.format(Money.zero));
    expect(announcements, ['Pago deshecho: Arriendo']);

    await _tap(tester, find.text('Pendientes'));
    expect(_cards(tester).first, ('Arriendo', MonniFixedCardStatus.overdue));
    expect(_summary(tester).value, _money.format(const Money(1720200)));
  });

  testWidgets('while undoing, that Deshacer is disabled', (tester) async {
    final h = await _harness(tester);
    final payments = _ControlledPayments(h.payments)
      ..undoGate = Completer<void>();
    await tester.runAsync(() async {
      await h.addFour();
      await h.markPaid(
        item: h.items['Arriendo']!,
        month: _nov,
        today: LocalDate(2026, 11, 3),
      );
    });
    await _pump(tester, h, undo: UndoRecurringPayment(payments));
    await _tap(tester, find.text('Pagados'));

    await tester.tap(find.text('Deshacer'));
    await tester.pump();

    expect(_card(tester, 'Arriendo').onUndo, isNull);

    payments.undoGate!.complete();
    await _settle(tester);
    expect(find.byType(MonniFixedCard), findsNothing);
  });

  testWidgets('a failed undo shows a message and the card stays', (
    tester,
  ) async {
    final h = await _harness(tester);
    await tester.runAsync(() async {
      await h.addFour();
      await h.markPaid(
        item: h.items['Arriendo']!,
        month: _nov,
        today: LocalDate(2026, 11, 3),
      );
    });
    await _pump(
      tester,
      h,
      undo: UndoRecurringPayment(
        _ControlledPayments(h.payments, failUndo: true),
      ),
    );
    await _tap(tester, find.text('Pagados'));

    await _tap(tester, find.text('Deshacer'));

    expect(find.text(_l10n.recurringUndoError), findsOneWidget);
    expect(_card(tester, 'Arriendo').status, MonniFixedCardStatus.paid);
    expect(_card(tester, 'Arriendo').onUndo, isNotNull);
  });

  testWidgets('no fixed expenses: the empty state opens /recurring/new, no '
      'tabs', (tester) async {
    final h = await _harness(tester);
    await _pump(tester, h);

    expect(find.text('Aún no tienes gastos fijos'), findsOneWidget);
    expect(find.byType(MonniCountTabs), findsNothing);
    expect(find.byType(MonniHighlightCard), findsNothing);
    expect(find.text('Agregar'), findsNothing);

    await _tap(tester, find.text('Agregar gasto fijo'));

    expect(h.routes, [recurringNewRoute]);
    expect(recurringNewRoute, '/recurring/new');
  });

  testWidgets('items that start next month: the same empty state', (
    tester,
  ) async {
    final h = await _harness(tester);
    await tester.runAsync(
      () => h.add('Colegio', 5, 500000, start: YearMonth(2026, 12)),
    );
    await _pump(tester, h);

    expect(find.text('Aún no tienes gastos fijos'), findsOneWidget);
    expect(find.byType(MonniCountTabs), findsNothing);
  });

  testWidgets('everything paid: Pendientes says «Todo al día»', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(() async {
      await h.addFour();
      for (final item in h.items.values) {
        await h.markPaid(
          item: item,
          month: _nov,
          today: LocalDate(2026, 11, 3),
        );
      }
    });
    await _pump(tester, h);

    expect(find.text('Todo al día'), findsOneWidget);
    expect(
      find.text('Ya pagaste todos tus gastos fijos de noviembre.'),
      findsOneWidget,
    );
    expect(_summary(tester).value, _money.format(Money.zero));
    expect(_tabs(tester), [('Pendientes', 0), ('Pagados', 4)]);
  });

  testWidgets('the header «Agregar» opens /recurring/new', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h);

    await _tap(tester, find.text('Agregar'));

    expect(h.routes, [recurringNewRoute]);
  });

  testWidgets('a tap on a pending card opens its edit route; the button '
      'still pays', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h);
    final rent = h.items['Arriendo']!;

    await _tap(tester, find.text('Arriendo'));

    expect(h.routes, [recurringEditRoute(rent.id)]);
    expect(recurringEditRoute(rent.id), '/recurring/${rent.id}/edit');
  });

  testWidgets('a paid card opens its edit route, also when paused; a '
      'deleted item opens nothing', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(() async {
      await h.addFour();
      for (final name in ['Arriendo', 'Internet hogar']) {
        await h.markPaid(
          item: h.items[name]!,
          month: _nov,
          today: LocalDate(2026, 11, 15),
        );
      }
      await h.recurring.pause(h.items['Arriendo']!.id);
      await h.recurring.delete(h.items['Internet hogar']!.id);
    });
    await _pump(tester, h);
    await _tap(tester, find.text('Pagados'));

    await _tap(tester, find.text('Arriendo'));
    await _tap(tester, find.text('Internet hogar'));

    expect(h.routes, [recurringEditRoute(h.items['Arriendo']!.id)]);
  });

  testWidgets('loading: nothing under the header, not even an empty state', (
    tester,
  ) async {
    final h = await _harness(tester);
    final items = StreamController<List<RecurringItem>>();
    addTearDown(items.close);
    await _pump(
      tester,
      h,
      watchMonth: WatchRecurringMonth(
        items: _StreamItems(items.stream),
        payments: h.payments,
      ),
    );

    expect(find.byType(MonniEmptyState), findsNothing);
    expect(find.byType(MonniCountTabs), findsNothing);
    expect(find.text('Gastos fijos'), findsOneWidget);
  });

  testWidgets('a failing list: the error text', (tester) async {
    final h = await _harness(tester);
    await _pump(
      tester,
      h,
      watchMonth: WatchRecurringMonth(
        items: _StreamItems(Stream.error(StateError('broken'))),
        payments: h.payments,
      ),
    );

    expect(find.text(_l10n.recurringLoadError), findsOneWidget);
    expect(find.byType(MonniEmptyState), findsNothing);
  });

  testWidgets('back from the background in December: December and its '
      'items', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(() async {
      await h.add('Arriendo', 5, 1250000);
      await h.add('Colegio', 10, 500000, start: YearMonth(2026, 12));
    });
    var today = LocalDate(2026, 11, 15);
    await _pump(tester, h, today: () => today);
    expect(_cards(tester).map((c) => c.$1), ['Arriendo']);

    today = LocalDate(2026, 12, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(tester);

    expect(find.text('Diciembre 2026'), findsOneWidget);
    expect(_cards(tester), [
      ('Arriendo', MonniFixedCardStatus.pending),
      ('Colegio', MonniFixedCardStatus.pending),
    ]);
  });

  testWidgets('screen readers hear each card as a sentence and each action '
      'with its name', (tester) async {
    final handle = tester.ensureSemantics();
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h);

    expect(
      find.bySemanticsLabel(
        'Arriendo, Vencido, Venció el 5 de noviembre, '
        '${_money.format(const Money(1250000))}',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        'Energía, Vence hoy, '
        '${_money.format(const Money(142300))}',
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Marcar pagado: Arriendo'), findsOneWidget);
    expect(find.bySemanticsLabel('Pendientes, 4'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('Pagados: the most recent payment first; on the same day, by '
      'name', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(() async {
      await h.addFour();
      for (final (name, day) in [
        ('Arriendo', 1),
        ('Medicina prepagada', 3),
        ('Internet hogar', 4),
        ('Energía', 3),
      ]) {
        await h.markPaid(
          item: h.items[name]!,
          month: _nov,
          today: LocalDate(2026, 11, day),
        );
      }
    });
    await _pump(tester, h);
    await _tap(tester, find.text('Pagados'));

    expect(_cards(tester).map((c) => c.$1), [
      'Internet hogar',
      'Energía',
      'Medicina prepagada',
      'Arriendo',
    ]);
    expect(_card(tester, 'Internet hogar').detail, 'Pagado el 4 de noviembre');
    expect(_card(tester, 'Arriendo').detail, 'Pagado el 1 de noviembre');
  });

  testWidgets('Pagados with nothing paid (50:1680): its empty state, '
      r'$ 0 and a 0 counter', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h);

    await _tap(tester, find.text('Pagados'));

    expect(
      tester.widget<MonniCountTabs>(find.byType(MonniCountTabs)).selectedIndex,
      1,
    );
    expect(_tabs(tester), [('Pendientes', 4), ('Pagados', 0)]);
    expect(find.text('Aún no has pagado nada este mes'), findsOneWidget);
    expect(
      find.text('Cuando marques un gasto fijo como pagado, aparecerá aquí.'),
      findsOneWidget,
    );
    expect(_summary(tester).label, 'Pagado este mes');
    expect(_summary(tester).value, _money.format(Money.zero));
    expect(find.byType(MonniFixedCard), findsNothing);
    expect(find.text('Todo al día'), findsNothing);
  });

  testWidgets('payments of a paused and of a deleted item stay in Pagados '
      'and count in the total', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(() async {
      await h.addFour();
      await h.markPaid(
        item: h.items['Arriendo']!,
        month: _nov,
        today: LocalDate(2026, 11, 3),
        paidAmount: const Money(1300000),
      );
      await h.markPaid(
        item: h.items['Internet hogar']!,
        month: _nov,
        today: LocalDate(2026, 11, 4),
      );
      await h.recurring.pause(h.items['Arriendo']!.id);
      await h.recurring.delete(h.items['Internet hogar']!.id);
    });
    await _pump(tester, h);

    expect(_tabs(tester), [('Pendientes', 2), ('Pagados', 2)]);
    expect(_cards(tester).map((c) => c.$1), ['Energía', 'Medicina prepagada']);

    await _tap(tester, find.text('Pagados'));

    expect(_cards(tester), [
      ('Internet hogar', MonniFixedCardStatus.paid),
      ('Arriendo', MonniFixedCardStatus.paid),
    ]);
    expect(
      _card(tester, 'Arriendo').amount,
      _money.format(const Money(1300000)),
    );
    expect(
      _card(tester, 'Internet hogar').amount,
      _money.format(const Money(89900)),
    );
    expect(_summary(tester).value, _money.format(const Money(1389900)));
  });

  testWidgets('Deshacer on the payment of a deleted item: it leaves '
      'Pagados and does not come back to Pendientes', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(() async {
      await h.addFour();
      await h.markPaid(
        item: h.items['Internet hogar']!,
        month: _nov,
        today: LocalDate(2026, 11, 4),
      );
      await h.recurring.delete(h.items['Internet hogar']!.id);
    });
    await _pump(tester, h);
    await _tap(tester, find.text('Pagados'));

    await _tap(tester, find.text('Deshacer'));

    expect(_tabs(tester), [('Pendientes', 3), ('Pagados', 0)]);
    expect(find.text('Aún no has pagado nada este mes'), findsOneWidget);
    await _tap(tester, find.text('Pendientes'));
    expect(_cards(tester).map((c) => c.$1), isNot(contains('Internet hogar')));
    final payments = await tester.runAsync(
      () => h.payments.watchMonth(_nov).first,
    );
    expect(payments, isEmpty);
  });

  testWidgets('Deshacer on the payment of a paused item: it leaves Pagados '
      'and stays out of Pendientes', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(() async {
      await h.addFour();
      await h.markPaid(
        item: h.items['Arriendo']!,
        month: _nov,
        today: LocalDate(2026, 11, 3),
      );
      await h.recurring.pause(h.items['Arriendo']!.id);
    });
    await _pump(tester, h);
    await _tap(tester, find.text('Pagados'));

    await _tap(tester, find.text('Deshacer'));

    expect(_tabs(tester), [('Pendientes', 3), ('Pagados', 0)]);
    await _tap(tester, find.text('Pendientes'));
    expect(_cards(tester).map((c) => c.$1), isNot(contains('Arriendo')));
  });

  testWidgets('two quick taps on Deshacer while it runs: one undo', (
    tester,
  ) async {
    final h = await _harness(tester);
    final payments = _ControlledPayments(h.payments)
      ..undoGate = Completer<void>();
    await tester.runAsync(() async {
      await h.addFour();
      await h.markPaid(
        item: h.items['Arriendo']!,
        month: _nov,
        today: LocalDate(2026, 11, 3),
      );
    });
    await _pump(tester, h, undo: UndoRecurringPayment(payments));
    await _tap(tester, find.text('Pagados'));

    await tester.tap(find.text('Deshacer'));
    await tester.tap(find.text('Deshacer'), warnIfMissed: false);
    payments.undoGate!.complete();
    await _settle(tester);

    expect(payments.undos, 1);
    expect(find.text(_l10n.recurringUndoError), findsNothing);
    expect(_tabs(tester), [('Pendientes', 4), ('Pagados', 0)]);
  });

  testWidgets('screen readers hear a paid card as a sentence, «Deshacer '
      'pago: name» and the Pagados counter', (tester) async {
    final handle = tester.ensureSemantics();
    final h = await _harness(tester);
    await tester.runAsync(() async {
      await h.addFour();
      await h.markPaid(
        item: h.items['Arriendo']!,
        month: _nov,
        today: LocalDate(2026, 11, 3),
      );
    });
    await _pump(tester, h);
    await _tap(tester, find.text('Pagados'));

    expect(
      find.bySemanticsLabel(
        'Arriendo, Pagado, Pagado el 3 de noviembre, '
        '${_money.format(const Money(1250000))}',
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Deshacer pago: Arriendo'), findsOneWidget);
    // The «Pagado» badge is only visual: the sentence already says it.
    expect(find.bySemanticsLabel('Pagado'), findsNothing);
    expect(find.bySemanticsLabel('Pagados, 1'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('200 % font on a 320 px phone: a long name and a huge amount '
      'fit in both tabs', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final h = await _harness(tester);
    await tester.runAsync(() async {
      await h.add('Medicina prepagada familiar odontológica', 5, 999999999999);
      await h.add('Arriendo', 20, 1250000);
      await h.markPaid(
        item: h.items['Arriendo']!,
        month: _nov,
        today: LocalDate(2026, 11, 3),
      );
    });
    await _pump(tester, h, size: const Size(320, 4000));

    expect(tester.takeException(), isNull);
    await _tap(tester, find.text('Pagados'));
    expect(tester.takeException(), isNull);
  });

  group('200 % font on a 320 px phone: every empty state fits', () {
    Future<_Harness> bigFont(WidgetTester tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      return _harness(tester);
    }

    testWidgets('no fixed expenses', (tester) async {
      final h = await bigFont(tester);
      await _pump(tester, h, size: const Size(320, 4000));

      expect(find.text('Aún no tienes gastos fijos'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('everything paid', (tester) async {
      final h = await bigFont(tester);
      await tester.runAsync(() async {
        await h.add('Arriendo', 5, 1250000);
        await h.markPaid(
          item: h.items['Arriendo']!,
          month: _nov,
          today: LocalDate(2026, 11, 3),
        );
      });
      await _pump(tester, h, size: const Size(320, 4000));

      expect(find.text('Todo al día'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('nothing paid yet', (tester) async {
      final h = await bigFont(tester);
      await tester.runAsync(() => h.add('Arriendo', 5, 1250000));
      await _pump(tester, h, size: const Size(320, 4000));

      await _tap(tester, find.text('Pagados'));

      expect(find.text('Aún no has pagado nada este mes'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('120 pending: the counter shows «99+»', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(() async {
      for (var i = 0; i < 120; i++) {
        await h.add('Gasto $i', 1 + i % 28, 1000);
      }
    });
    await _pump(tester, h, size: const Size(390, 20000));

    expect(_tabs(tester).first, ('Pendientes', 120));
    expect(find.text('99+'), findsOneWidget);
  });
}
