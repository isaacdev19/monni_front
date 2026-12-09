import 'package:app/src/categories/categories_providers.dart';
import 'package:app/src/first_use/first_use_providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:l10n/l10n.dart';

/// Prepares the app before the first frame and returns its container.
///
/// Opens the database and creates the default categories if the table is
/// empty. Safe to run on every launch. A failure stops the launch and
/// shows the error. Also reads whether the first-use steps were seen, so
/// the first frame is already the right screen; that one never fails.
Future<ProviderContainer> bootstrap({
  List<Override> overrides = const [],
}) async {
  final container = ProviderContainer(overrides: overrides);
  try {
    await container
        .read(defaultCategoriesSeederProvider)
        .seedIfEmpty(lookupAppLocalizations(const Locale('es')));
    await container.read(firstUseSeenProvider.notifier).load();
  } catch (_) {
    container.dispose();
    rethrow;
  }
  return container;
}
