import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:l10n/l10n.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_recurring/monni_recurring.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/test_database.dart';

const _header = 'Próximos pagos fijos';
const _money = MoneyFormat();

String _pesos(int pesos) => _money.format(Money(pesos));

/// Real repositories on an in-memory database, as `app` wires them.
final class _Harness {
  _Harness(this.categories, this.recurring, this.payments);

  final DriftCategoryRepository categories;
  final DriftRecurringRepository recurring;
  final RecurringPayments payments;
  late final Category home;
  late final Category utilities;
  final Map<String, RecurringItem> items = {};

  MarkRecurringPaid get markPaid => MarkRecurringPaid(payments);

  Future<RecurringItem> add(
    String name,
    int day,
    int pesos, {
    YearMonth? start,
    Category? category,
  }) async => items[name] = await recurring.create(
    RecurringItemInput(
      name: name,
      amount: Money(pesos),
      categoryId: (category ?? home).id,
      dayOfMonth: day,
      startMonth: start ?? YearMonth(2026, 1),
    ),
  );

  /// The four items of Figma 12:426.
  Future<void> addFour() async {
    await add('Arriendo', 5, 1250000);
    await add('Internet hogar', 10, 89900, category: utilities);
    await add('Energía', 15, 142300, category: utilities);
    await add('Medicina prepagada', 20, 238000);
  }

  Future<void> pay(String name, {int day = 3}) => payments.pay(
    item: items[name]!,
    amount: items[name]!.amount,
    date: LocalDate(2026, 11, day),
  );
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
    h.utilities = await categories.create(
      name: 'Servicios',
      kind: EntryKind.expense,
      icon: CategoryIcon.bolt,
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

/// The section under a 28 px marker, as Inicio places it (Figma: 346 px
/// wide on a 390 px phone), with a «Después» line under it.
Future<void> _pump(
  WidgetTester tester,
  _Harness h, {
  LocalDate Function()? today,
  WatchRecurringMonth? watchMonth,
  Size size = const Size(390, 1600),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: MonniTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          children: [
            const SizedBox(key: Key('before'), height: 28),
            UpcomingRecurring(
              watchMonth:
                  watchMonth ??
                  WatchRecurringMonth(items: h.recurring, payments: h.payments),
              categories: h.categories,
              markPaid: h.markPaid,
              header: () => const Text(_header),
              today: today ?? () => LocalDate(2026, 11, 10),
            ),
            const Text('Después'),
          ],
        ),
      ),
    ),
  );
  await _settle(tester);
}

List<(String, MonniBillStatus, String)> _bills(WidgetTester tester) => [
  for (final card in tester.widgetList<MonniBillCard>(
    find.byType(MonniBillCard),
  ))
    (card.name, card.status, card.dateLabel),
];

MonniBillCard _bill(WidgetTester tester, String name) => tester
    .widgetList<MonniBillCard>(find.byType(MonniBillCard))
    .singleWhere((c) => c.name == name);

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
  testWidgets('the three nearest: overdue first, then today, then by day; '
      'the fourth waits', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h);

    expect(find.text(_header), findsOneWidget);
    expect(_bills(tester), [
      ('Arriendo', MonniBillStatus.overdue, 'Venció 05 Nov'),
      ('Internet hogar', MonniBillStatus.dueToday, 'Vence hoy'),
      ('Energía', MonniBillStatus.upcoming, '15 Nov'),
    ]);
    expect(find.text('Medicina prepagada'), findsNothing);
    expect(find.textContaining('+'), findsNothing);
    expect(_bill(tester, 'Arriendo').amount, _pesos(1250000));
    expect(_bill(tester, 'Energía').amount, _pesos(142300));
    // Icons come from the categories.
    expect(_bill(tester, 'Arriendo').glyph, CategoryIcon.house.glyph);
    expect(_bill(tester, 'Energía').glyph, CategoryIcon.bolt.glyph);
    expect(_bill(tester, 'Energía').tone, CategoryIcon.bolt.tone);
  });

  testWidgets('three cards share the row in Figma sizes, 14 px under the '
      'heading', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h);

    final rects = [
      for (final name in ['Arriendo', 'Internet hogar', 'Energía'])
        tester.getRect(find.byKey(ValueKey('bill-${h.items[name]!.id}'))),
    ];
    for (final rect in rects) {
      expect(rect.width, closeTo(108, 0.5));
      expect(rect.top, rects.first.top);
      expect(rect.height, rects.first.height);
    }
    expect(rects[1].left - rects[0].right, closeTo(11, 0.5));
    final header = tester.getRect(find.text(_header));
    expect(rects.first.top - header.bottom, closeTo(14, 0.5));
  });

  testWidgets('one pending card keeps the width of a third', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(() async {
      await h.addFour();
      await h.pay('Arriendo');
      await h.pay('Internet hogar');
      await h.pay('Energía');
    });
    await _pump(tester, h);

    expect(_bills(tester).map((b) => b.$1), ['Medicina prepagada']);
    expect(tester.getSize(find.byType(MonniBillCard)).width, closeTo(108, 0.5));
  });

  testWidgets('every expense paid: «Todo al día» with the heading', (
    tester,
  ) async {
    final h = await _harness(tester);
    await tester.runAsync(() async {
      await h.addFour();
      for (final name in h.items.keys.toList()) {
        await h.pay(name);
      }
    });
    await _pump(tester, h);

    expect(find.text(_header), findsOneWidget);
    expect(find.byType(MonniBillCard), findsNothing);
    final notice = tester.widget<MonniNotice>(find.byType(MonniNotice));
    expect(notice.title, 'Todo al día');
    expect(notice.description, 'No tienes pagos fijos pendientes este mes.');
    expect(notice.variant, MonniNoticeVariant.card);
  });

  testWidgets('no fixed expenses: no heading and no gap', (tester) async {
    final h = await _harness(tester);
    await _pump(tester, h);

    expect(find.text(_header), findsNothing);
    expect(tester.getSize(find.byType(UpcomingRecurring)).height, 0);
    final before = tester.getRect(find.byKey(const Key('before')));
    expect(tester.getRect(find.text('Después')).top, before.bottom);
  });

  testWidgets('nothing applies this month (starts in 2027): no section', (
    tester,
  ) async {
    final h = await _harness(tester);
    await tester.runAsync(
      () => h.add('Seguro', 5, 90000, start: YearMonth(2027, 1)),
    );
    await _pump(tester, h);

    expect(find.text(_header), findsNothing);
    expect(tester.getSize(find.byType(UpcomingRecurring)).height, 0);
  });

  testWidgets('before the first list there is nothing', (tester) async {
    final h = await _harness(tester);
    final never = StreamController<List<RecurringItem>>();
    addTearDown(never.close);
    await _pump(
      tester,
      h,
      watchMonth: WatchRecurringMonth(
        items: _StreamItems(never.stream),
        payments: h.payments,
      ),
    );

    expect(find.text(_header), findsNothing);
    expect(tester.getSize(find.byType(UpcomingRecurring)).height, 0);
  });

  testWidgets('a failed read keeps the heading and says so', (tester) async {
    final h = await _harness(tester);
    await _pump(
      tester,
      h,
      watchMonth: WatchRecurringMonth(
        items: _StreamItems(Stream.error(StateError('disk'))),
        payments: h.payments,
      ),
    );

    expect(find.text(_header), findsOneWidget);
    expect(find.text('No se pudieron cargar tus pagos fijos.'), findsOneWidget);
    expect(find.byType(MonniBillCard), findsNothing);
  });

  testWidgets('a tap opens «Confirmar pago» for that item; confirming '
      'brings the fourth in', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h);

    await tester.tap(find.text('Internet hogar'));
    await _settle(tester);
    final sheet = tester.widget<RecurringPaySheet>(
      find.byType(RecurringPaySheet),
    );
    expect(sheet.item.id, h.items['Internet hogar']!.id);
    expect(sheet.month, YearMonth(2026, 11));

    await tester.tap(find.text('Confirmar pago'));
    await _settle(tester);

    expect(find.byType(RecurringPaySheet), findsNothing);
    expect(_bills(tester).map((b) => b.$1), [
      'Arriendo',
      'Energía',
      'Medicina prepagada',
    ]);
  });

  testWidgets('a double tap opens one sheet; the cards wait while it is '
      'open', (tester) async {
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h);

    await tester.tap(find.text('Arriendo'));
    await tester.tap(find.text('Arriendo'), warnIfMissed: false);
    await _settle(tester);
    expect(find.byType(RecurringPaySheet), findsOneWidget);
    Navigator.of(tester.element(find.byType(RecurringPaySheet))).pop();
    await _settle(tester);

    // Two taps in the same frame, before the cards rebuild.
    final tap = _bill(tester, 'Arriendo').onTap!;
    tap();
    tap();
    await _settle(tester);

    expect(find.byType(RecurringPaySheet), findsOneWidget);
    expect(_bill(tester, 'Energía').onTap, isNull);

    Navigator.of(tester.element(find.byType(RecurringPaySheet))).pop();
    await _settle(tester);
    expect(find.byType(RecurringPaySheet), findsNothing);
    expect(_bill(tester, 'Energía').onTap, isNotNull);
  });

  testWidgets('paying or undoing elsewhere updates the section', (
    tester,
  ) async {
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h);

    await tester.runAsync(() => h.pay('Arriendo'));
    await _settle(tester);
    expect(_bills(tester).map((b) => b.$1), [
      'Internet hogar',
      'Energía',
      'Medicina prepagada',
    ]);

    await tester.runAsync(
      () => h.payments.undo(h.items['Arriendo']!.id, YearMonth(2026, 11)),
    );
    await _settle(tester);
    expect(_bills(tester).first.$1, 'Arriendo');
  });

  testWidgets('screen readers hear each card once, with the status in words', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h);

    for (final label in [
      'Arriendo, vencido el 5 de noviembre, ${_pesos(1250000)}',
      'Internet hogar, vence hoy, ${_pesos(89900)}',
      'Energía, vence el 15 de noviembre, ${_pesos(142300)}',
    ]) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(
          label: label,
          hint: 'Confirmar pago',
          isButton: true,
          hasTapAction: true,
        ),
      );
    }
    expect(find.bySemanticsLabel('Venció 05 Nov'), findsNothing);
    handle.dispose();
  });

  testWidgets('at 200 % the cards go one per line, with long names and '
      'whole amounts', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final h = await _harness(tester);
    await tester.runAsync(() async {
      await h.add('Medicina prepagada con odontología', 5, 1250000);
      await h.add('Internet hogar', 10, 89900);
    });
    await _pump(tester, h, size: const Size(320, 2400));

    expect(tester.takeException(), isNull);
    final cards = find.byType(MonniBillCard);
    final first = tester.getRect(cards.at(0));
    final second = tester.getRect(cards.at(1));
    expect(first.width, closeTo(276, 0.5));
    expect(second.top, greaterThan(first.bottom));
    expect(find.text(_pesos(1250000)), findsOneWidget);
  });

  testWidgets('a narrow width at normal size also goes one per line', (
    tester,
  ) async {
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h, size: const Size(300, 1600));

    expect(tester.takeException(), isNull);
    final cards = find.byType(MonniBillCard);
    expect(
      tester.getRect(cards.at(1)).top,
      greaterThan(tester.getRect(cards.at(0)).bottom),
    );
  });

  testWidgets('back from the background the next day: «Vence hoy» turns '
      'into «Venció»', (tester) async {
    var today = LocalDate(2026, 11, 10);
    final h = await _harness(tester);
    await tester.runAsync(h.addFour);
    await _pump(tester, h, today: () => today);
    expect(_bill(tester, 'Internet hogar').dateLabel, 'Vence hoy');

    today = LocalDate(2026, 11, 11);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(tester);

    expect(_bill(tester, 'Internet hogar').dateLabel, 'Venció 10 Nov');
    expect(_bill(tester, 'Internet hogar').status, MonniBillStatus.overdue);
  });
}
