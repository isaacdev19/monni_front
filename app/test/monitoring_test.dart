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
  });
}
