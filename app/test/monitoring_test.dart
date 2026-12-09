import 'package:app/src/monitoring/sentry_setup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

void main() {
  group('configureSentry', () {
    test('release builds report to production and sample 10 % of traces', () {
      final options = SentryFlutterOptions();
      configureSentry(options, release: true);
      expect(options.environment, 'production');
      expect(options.tracesSampleRate, releaseTracesSampleRate);
      expect(options.sendDefaultPii, isFalse);
    });

    test('debug builds report to debug and keep every trace', () {
      final options = SentryFlutterOptions();
      configureSentry(options, release: false);
      expect(options.environment, 'debug');
      expect(options.tracesSampleRate, 1);
      expect(options.sendDefaultPii, isFalse);
    });

    test('leaves release and dist to --dart-define', () {
      // build_release.sh passes SENTRY_RELEASE and SENTRY_DIST, and the
      // uploaded symbols use the same name. Setting them here would break
      // the match, and leaving them empty lets the SDK fall back to the
      // package id, so the script must always pass them.
      final options = SentryFlutterOptions();
      configureSentry(options, release: true);
      expect(options.release, isNull);
      expect(options.dist, isNull);
    });

    test('keeps the SDK off when no DSN is passed', () {
      // A null DSN makes Sentry.init throw before the app runs, so a build
      // without SENTRY_DSN would never leave the splash screen. '' turns the
      // SDK off instead.
      final options = SentryFlutterOptions();
      configureSentry(options, release: true);
      expect(options.dsn, isEmpty);
    });

    testWidgets('lets the app start without a DSN', (tester) async {
      var started = false;
      await tester.runAsync(
        () => SentryFlutter.init(
          (options) => configureSentry(options, release: false),
          appRunner: () => started = true,
        ),
      );
      expect(started, isTrue);
      await tester.runAsync(Sentry.close);
    });

    test('uses the DSN passed with --dart-define', () {
      const dsn = 'https://key@o1.ingest.us.sentry.io/1';
      final options = SentryFlutterOptions();
      configureSentry(options, release: true, dsn: dsn);
      expect(options.dsn, dsn);
    });
  });
}
