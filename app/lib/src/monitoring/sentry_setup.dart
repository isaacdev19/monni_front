import 'package:sentry_flutter/sentry_flutter.dart';

/// Share of traces sent from release builds.
const double releaseTracesSampleRate = 0.1;

/// Sets the Sentry options for the build mode.
///
/// The DSN is not here: the SDK reads `SENTRY_DSN` from `--dart-define`
/// (see the README). Without it the SDK stays off, which is what tests and
/// builds without the key get. Errors, crashes and logs are on by default.
///
/// No personal data: monni holds the user's money, so IP addresses and
/// other default PII stay off.
void configureSentry(SentryFlutterOptions options, {required bool release}) {
  options
    ..environment = release ? 'production' : 'debug'
    ..tracesSampleRate = release ? releaseTracesSampleRate : 1
    ..sendDefaultPii = false;
}
