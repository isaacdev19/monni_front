import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infrastructure/infrastructure.dart';
import 'package:monni_budget/monni_budget.dart';
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_recurring/monni_recurring.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/test_database.dart';

final _nov = YearMonth(2026, 11);
final _dec = YearMonth(2026, 12);

final class _Harness {
  _Harness(this.db, this.categories, this.transactions, this.recurring)
    : payments = TransactionRecurringPayments(transactions);

  final MonniDatabase db;
  final DriftCategoryRepository categories;
  final DriftTransactionRepository transactions;
  final DriftRecurringRepository recurring;
  final TransactionRecurringPayments payments;
  late final Category home;
  late final RecurringItem rent;

  MarkRecurringPaid get markPaid => MarkRecurringPaid(payments);
  UndoRecurringPayment get undo => UndoRecurringPayment(payments);

  /// Every row of the table, deleted ones too.
  Future<List<TransactionRow>> rows() => db.select(db.transactions).get();

  Future<List<TransactionRow>> liveRows() async => [
    for (final row in await rows())
      if (row.deletedAt == null) row,
  ];
}

Future<_Harness> _harness({YearMonth? start}) async {
  final db = openTestDatabase();
  final clock = steppingClock();
  final categories = DriftCategoryRepository(db, now: clock);
  final h = _Harness(
    db,
    categories,
    DriftTransactionRepository(db, categories: categories, now: clock),
    DriftRecurringRepository(db, categories: categories, now: clock),
  );
  h.home = await categories.create(
    name: 'Hogar',
    kind: EntryKind.expense,
    icon: CategoryIcon.house,
  );
  h.rent = await h.recurring.create(
    RecurringItemInput(
      name: 'Arriendo',
      amount: const Money(1250000),
      categoryId: h.home.id,
      dayOfMonth: 5,
      startMonth: start ?? YearMonth(2026, 1),
    ),
  );
  return h;
}

void main() {
  group('mark paid', () {
    test(
      'with the usual amount: a fixed expense of the item, dated today',
      () async {
        final h = await _harness();

        final payment = await h.markPaid(
          item: h.rent,
          month: _nov,
          today: LocalDate(2026, 11, 3),
        );

        expect(payment.amount, const Money(1250000));
        expect(payment.date, LocalDate(2026, 11, 3));
        expect(payment.recurringItemId, h.rent.id);
        final transaction = (await h.transactions.findById(payment.id))!;
        expect(transaction.kind, EntryKind.expense);
        expect(transaction.amount, const Money(1250000));
        expect(transaction.categoryId, h.home.id);
        expect(transaction.date, LocalDate(2026, 11, 3));
        expect(transaction.note, 'Arriendo');
        expect(transaction.isFixed, isTrue);
        expect(transaction.recurringItemId, h.rent.id);
      },
    );

    test('with an adjusted amount: only this month changes', () async {
      final h = await _harness();

      final payment = await h.markPaid(
        item: h.rent,
        month: _nov,
        today: LocalDate(2026, 11, 3),
        paidAmount: const Money(1300000),
      );

      expect(payment.amount, const Money(1300000));
      expect(
        (await h.recurring.findById(h.rent.id))!.amount,
        const Money(1250000),
      );
    });

    test('twice, or twice at once: a single transaction', () async {
      final h = await _harness();
      final today = LocalDate(2026, 11, 3);

      final first = await h.markPaid(item: h.rent, month: _nov, today: today);
      final again = await h.markPaid(
        item: h.rent,
        month: _nov,
        today: today,
        paidAmount: const Money(1),
      );
      final both = await Future.wait([
        h.markPaid(item: h.rent, month: _nov, today: today),
        h.markPaid(item: h.rent, month: _nov, today: today),
      ]);

      expect({again.id, both[0].id, both[1].id}, {first.id});
      expect(again.amount, const Money(1250000));
      expect(await h.rows(), hasLength(1));
    });

    test('a past month: dated its last day, counted in that month', () async {
      final h = await _harness();

      final payment = await h.markPaid(
        item: h.rent,
        month: _nov,
        today: LocalDate(2026, 12, 1),
      );

      expect(payment.date, LocalDate(2026, 11, 30));
      expect(
        (await h.transactions.watchMonthSummary(_nov).first).expenses,
        const Money(1250000),
      );
      expect(
        (await h.transactions.watchMonthSummary(_dec).first).expenses,
        Money.zero,
      );
    });

    test('across the new year: December paid on January 2', () async {
      final h = await _harness();

      final payment = await h.markPaid(
        item: h.rent,
        month: _dec,
        today: LocalDate(2027, 1, 2),
      );

      expect(payment.date, LocalDate(2026, 12, 31));
      expect(
        await h.transactions.watchMonth(YearMonth(2027, 1)).first,
        isEmpty,
      );
    });

    test('other transactions and months stay as they were', () async {
      final h = await _harness();
      final salary = await h.categories.create(
        name: 'Salario',
        kind: EntryKind.income,
        icon: CategoryIcon.banknote,
      );
      await h.transactions.create(
        TransactionInput(
          kind: EntryKind.income,
          amount: const Money(5000000),
          categoryId: salary.id,
          date: LocalDate(2026, 11, 1),
        ),
      );
      final before = await h.rows();

      await h.markPaid(
        item: h.rent,
        month: _nov,
        today: LocalDate(2026, 11, 3),
      );

      final after = await h.rows();
      expect(after, hasLength(before.length + 1));
      expect(
        after.where((r) => r.id == before.single.id).single,
        before.single,
      );
      expect(await h.payments.watchMonth(_dec).first, isEmpty);
    });

    test(
      'amount 0, -1 or above the maximum: rejected, nothing written',
      () async {
        final h = await _harness();

        for (final pesos in [0, -1, Money.maxPesos + 1]) {
          await expectLater(
            h.markPaid(
              item: h.rent,
              month: _nov,
              today: LocalDate(2026, 11, 3),
              paidAmount: Money(pesos),
            ),
            throwsA(isA<RecurringPaymentAmountInvalid>()),
          );
        }
        expect(await h.rows(), isEmpty);
      },
    );

    test(
      'paused, out of range or a future month: RecurringNotDueInMonth',
      () async {
        final h = await _harness(start: _dec);
        final today = LocalDate(2026, 11, 3);

        // Starts in December: not due in November.
        await expectLater(
          h.markPaid(item: h.rent, month: _nov, today: today),
          throwsA(isA<RecurringNotDueInMonth>()),
        );
        // December has not started.
        await expectLater(
          h.markPaid(item: h.rent, month: _dec, today: today),
          throwsA(isA<RecurringNotDueInMonth>()),
        );
        await h.recurring.pause(h.rent.id);
        final paused = (await h.recurring.findById(h.rent.id))!;
        await expectLater(
          h.markPaid(item: paused, month: _dec, today: LocalDate(2026, 12, 3)),
          throwsA(isA<RecurringNotDueInMonth>()),
        );
        expect(await h.rows(), isEmpty);
      },
    );

    test('a deleted item: RecurringItemNotFound', () async {
      final h = await _harness();
      await h.recurring.delete(h.rent.id);

      await expectLater(
        h.markPaid(item: h.rent, month: _nov, today: LocalDate(2026, 11, 3)),
        throwsA(isA<RecurringItemNotFound>()),
      );
    });

    test('an item that kept an archived category can be paid', () async {
      final h = await _harness();
      await h.categories.archive(h.home.id);

      final payment = await h.markPaid(
        item: h.rent,
        month: _nov,
        today: LocalDate(2026, 11, 3),
      );

      expect(
        (await h.transactions.findById(payment.id))!.categoryId,
        h.home.id,
      );
    });
  });

  group('undo', () {
    test('soft deletes the payment of the month', () async {
      final h = await _harness();
      final payment = await h.markPaid(
        item: h.rent,
        month: _nov,
        today: LocalDate(2026, 11, 3),
      );

      await h.undo(itemId: h.rent.id, month: _nov);

      final row = (await h.rows()).single;
      expect(row.id, payment.id);
      expect(row.deletedAt, isNotNull);
      expect(await h.payments.watchMonth(_nov).first, isEmpty);
      expect(await h.transactions.watchMonth(_nov).first, isEmpty);
    });

    test('without a payment: nothing happens, nothing fails', () async {
      final h = await _harness();

      await h.undo(itemId: h.rent.id, month: _nov);

      expect(await h.rows(), isEmpty);
    });

    test(
      'undo and pay again: a new transaction with the usual amount',
      () async {
        final h = await _harness();
        final today = LocalDate(2026, 11, 3);
        final first = await h.markPaid(
          item: h.rent,
          month: _nov,
          today: today,
          paidAmount: const Money(1300000),
        );
        await h.undo(itemId: h.rent.id, month: _nov);

        final second = await h.markPaid(
          item: h.rent,
          month: _nov,
          today: today,
        );

        expect(second.id, isNot(first.id));
        expect(second.amount, const Money(1250000));
        expect((await h.liveRows()).single.id, second.id);
        expect(
          (await h.rows()).singleWhere((r) => r.id == first.id).deletedAt,
          isNotNull,
        );
      },
    );
  });

  group('the payment counts everywhere', () {
    test('Movimientos, Disponible and the category in Presupuesto; undo '
        'takes it all back', () async {
      final h = await _harness();
      final budgets = DriftBudgetRepository(h.db, categories: h.categories);
      await budgets.setLimit(_nov, h.home.id, const Money(2000000));
      final overview = watchBudgetOverviewFrom(
        budgets: budgets,
        transactions: h.transactions,
        categories: h.categories,
      );
      final today = LocalDate(2026, 11, 3);
      Future<Money> homeSpent() async => (await overview(
        _nov,
        today,
      ).first).categories.singleWhere((u) => u.categoryId == h.home.id).spent;

      expect(await homeSpent(), Money.zero);

      final payment = await h.markPaid(item: h.rent, month: _nov, today: today);

      expect((await h.transactions.watchMonth(_nov).first).map((t) => t.id), [
        payment.id,
      ]);
      final summary = await h.transactions.watchMonthSummary(_nov).first;
      expect(summary.expenses, const Money(1250000));
      expect(summary.available, const Money(-1250000));
      expect(await homeSpent(), const Money(1250000));

      await h.undo(itemId: h.rent.id, month: _nov);

      expect(await h.transactions.watchMonth(_nov).first, isEmpty);
      expect(
        (await h.transactions.watchMonthSummary(_nov).first).expenses,
        Money.zero,
      );
      expect(await homeSpent(), Money.zero);
    });

    test('pausing or deleting the item later keeps the payment', () async {
      final h = await _harness();
      final payment = await h.markPaid(
        item: h.rent,
        month: _nov,
        today: LocalDate(2026, 11, 3),
      );

      await h.recurring.pause(h.rent.id);
      expect((await h.payments.watchMonth(_nov).first).keys, [h.rent.id]);
      await h.recurring.delete(h.rent.id);

      final kept = (await h.transactions.findById(payment.id))!;
      expect(kept.isDeleted, isFalse);
      expect(
        (await h.transactions.watchMonthSummary(_nov).first).expenses,
        const Money(1250000),
      );
      expect(await h.payments.watchMonth(_nov).first, {h.rent.id: payment});
    });
  });
}
