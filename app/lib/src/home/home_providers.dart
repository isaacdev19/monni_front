import 'package:app/src/transactions/transactions_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monni_transactions/monni_transactions.dart';

/// Watches a month's summary and its change against the previous month,
/// for the «Disponible del mes» card on Inicio.
final Provider<WatchMonthOverview> watchMonthOverviewProvider =
    Provider<WatchMonthOverview>(
      (ref) => WatchMonthOverview(ref.watch(transactionRepositoryProvider)),
    );
