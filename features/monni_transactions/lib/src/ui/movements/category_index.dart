import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/foundation.dart' show VoidCallback;
import 'package:monni_categories/monni_categories.dart';
import 'package:monni_transactions/src/domain/transaction.dart';

/// Every category of both kinds, archived ones included, by id: what a
/// movement row needs for its name and icon.
///
/// It listens to [CategoryRepository.watchCategories] and calls `onChange`
/// on every update and `onError` on a failure. Call [dispose] when done.
final class CategoryIndex {
  /// Starts listening to [categories].
  CategoryIndex(
    CategoryRepository categories, {
    required VoidCallback onChange,
    required void Function(Object error) onError,
  }) {
    StreamSubscription<List<Category>> listen(EntryKind kind) =>
        categories.watchCategories(kind, includeArchived: true).listen((list) {
          _byKind[kind] = {for (final category in list) category.id: category};
          onChange();
        }, onError: onError);
    _subscriptions = [listen(EntryKind.expense), listen(EntryKind.income)];
  }

  final Map<EntryKind, Map<String, Category>> _byKind = {};
  late final List<StreamSubscription<List<Category>>> _subscriptions;

  /// The category of [transaction], or null while loading or when it can't
  /// be found.
  Category? of(Transaction transaction) =>
      _byKind[transaction.kind]?[transaction.categoryId];

  /// Stops listening.
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
  }
}
