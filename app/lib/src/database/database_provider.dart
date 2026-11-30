import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:infrastructure/infrastructure.dart';

/// Where the database lives: the `monni.sqlite` file on the device.
///
/// Tests override it with an in-memory executor.
final Provider<QueryExecutor> databaseExecutorProvider =
    Provider<QueryExecutor>((ref) => openMonniConnection());

/// The app's database, opened on first read and closed with the container.
///
/// Repositories receive it through their constructors; their providers
/// live in `app` too.
final Provider<MonniDatabase> databaseProvider = Provider<MonniDatabase>((ref) {
  final db = MonniDatabase(ref.watch(databaseExecutorProvider));
  ref.onDispose(db.close);
  return db;
});
