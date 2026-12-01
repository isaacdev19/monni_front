import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monni_transactions/monni_transactions.dart';

import '../support/transactions.dart';

Transaction _at(
  String id,
  String day, {
  EntryKind kind = EntryKind.expense,
  int pesos = 1000,
  DateTime? createdAt,
  bool deleted = false,
}) => transaction(
  id: id,
  kind: kind,
  pesos: pesos,
  date: LocalDate.parse(day),
  createdAt: createdAt ?? DateTime.utc(2026, 11, 30, 12),
  deleted: deleted,
);

List<String> _ids(DayGroup group) =>
    group.transactions.map((t) => t.id).toList();

void main() {
  test('no transactions give no groups', () {
    expect(DayGroup.groupByDay(const []), isEmpty);
  });

  test('groups by day, newest day first; a day without transactions does '
      'not appear', () {
    final groups = DayGroup.groupByDay([
      _at('a', '2026-11-28'),
      _at('b', '2026-11-30'),
      _at('c', '2026-11-02'),
      _at('d', '2026-11-30'),
    ]);

    expect(groups.map((g) => g.date.toString()), [
      '2026-11-30',
      '2026-11-28',
      '2026-11-02',
    ]);
    expect(groups.first.transactions, hasLength(2));
  });

  test('within a day, newest createdAt first; same createdAt falls back to '
      'id desc', () {
    final morning = DateTime.utc(2026, 11, 30, 9);
    final evening = DateTime.utc(2026, 11, 30, 21);
    final groups = DayGroup.groupByDay([
      _at('0001', '2026-11-30', createdAt: morning),
      _at('0003', '2026-11-30', createdAt: evening),
      _at('0002', '2026-11-30', createdAt: evening),
    ]);

    expect(_ids(groups.single), ['0003', '0002', '0001']);
  });

  test('net mixes income and expenses: positive day, negative day and zero '
      'day', () {
    final groups = DayGroup.groupByDay([
      _at('i1', '2026-11-30', kind: EntryKind.income, pesos: 3800000),
      _at('e1', '2026-11-30', pesos: 185400),
      _at('e2', '2026-11-30', pesos: 52700),
      _at('e3', '2026-11-29', pesos: 68200),
      _at('e4', '2026-11-29', pesos: 38600),
      _at('i2', '2026-11-28', kind: EntryKind.income, pesos: 50000),
      _at('e5', '2026-11-28', pesos: 50000),
    ]);

    expect(groups.map((g) => g.net.pesos), [3561900, -106800, 0]);
  });

  test('soft-deleted transactions are left out of groups and nets', () {
    final groups = DayGroup.groupByDay([
      _at('keep', '2026-11-30', pesos: 10000),
      _at('gone', '2026-11-30', pesos: 999999, deleted: true),
    ]);

    expect(_ids(groups.single), ['keep']);
    expect(groups.single.net, const Money(-10000));
  });

  test('a day whose only transactions are deleted does not appear', () {
    final groups = DayGroup.groupByDay([
      _at('a', '2026-11-30'),
      _at('b', '2026-11-29', deleted: true),
    ]);

    expect(groups.map((g) => g.date), [LocalDate(2026, 11, 30)]);
  });

  test('December 31 and January 1 are separate groups, January first', () {
    final groups = DayGroup.groupByDay([
      _at('dec', '2026-12-31'),
      _at('jan', '2027-01-01'),
    ]);

    expect(groups.map((g) => g.date.toString()), ['2027-01-01', '2026-12-31']);
  });

  test('groups by date, not by createdAt', () {
    // 9 p.m. on Nov 30 in Bogotá is 2 a.m. on Dec 1 in UTC.
    final lateInBogota = DateTime.utc(2026, 12, 1, 2);
    final groups = DayGroup.groupByDay([
      _at('late', '2026-11-30', createdAt: lateInBogota),
      _at('early', '2026-11-30', createdAt: DateTime.utc(2026, 11, 30, 14)),
    ]);

    expect(groups.single.date, LocalDate(2026, 11, 30));
    expect(_ids(groups.single), ['late', 'early']);
  });

  test('large amounts add up exactly', () {
    final groups = DayGroup.groupByDay([
      for (var i = 0; i < 100; i++)
        _at('i$i', '2026-11-30', kind: EntryKind.income, pesos: Money.maxPesos),
      _at('e', '2026-11-30', pesos: Money.maxPesos),
    ]);

    expect(groups.single.net, const Money(Money.maxPesos * 99));
  });

  test('does not depend on input order', () {
    final items = [
      _at('a', '2026-11-30', createdAt: DateTime.utc(2026, 11, 30, 8)),
      _at('b', '2026-11-29'),
      _at('c', '2026-11-30', createdAt: DateTime.utc(2026, 11, 30, 20)),
      _at('d', '2026-11-01', kind: EntryKind.income),
    ];

    expect(DayGroup.groupByDay(items.reversed), DayGroup.groupByDay(items));
    expect(DayGroup.groupByDay(items).expand(_ids), ['c', 'a', 'b', 'd']);
  });
}
