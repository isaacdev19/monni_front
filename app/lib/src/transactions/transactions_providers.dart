import 'package:app/src/categories/categories_providers.dart';
import 'package:app/src/clock/clock_providers.dart';
import 'package:app/src/database/database_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:monni_transactions/monni_transactions.dart';

/// The transactions repository. Typed as [TransactionRepository] so readers
/// depend on the interface only. It checks categories through the
/// categories feature's public repository.
final Provider<TransactionRepository> transactionRepositoryProvider =
    Provider<TransactionRepository>(
      (ref) => DriftTransactionRepository(
        ref.watch(databaseProvider),
        categories: ref.watch(categoryRepositoryProvider),
        now: ref.watch(nowProvider),
      ),
    );
