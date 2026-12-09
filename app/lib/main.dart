import 'package:app/src/bootstrap.dart';
import 'package:app/src/monitoring/sentry_setup.dart';
import 'package:app/src/router.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

Future<void> main() async {
  // Sentry starts first so a failing bootstrap is reported too.
  await SentryFlutter.init(
    (options) => configureSentry(options, release: kReleaseMode),
    appRunner: () async {
      MonniFonts.registerLicenses();
      final container = await bootstrap();
      runApp(
        SentryWidget(
          child: UncontrolledProviderScope(
            container: container,
            child: const MonniApp(),
          ),
        ),
      );
    },
  );
}

/// Root of the monni app. Must sit under a [ProviderScope].
class MonniApp extends ConsumerWidget {
  /// Creates the app.
  const MonniApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      // Spanish is the only locale, whatever the device language.
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: MonniTheme.light(),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
