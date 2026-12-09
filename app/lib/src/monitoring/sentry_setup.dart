import 'package:sentry_flutter/sentry_flutter.dart';

/// Share of traces sent from release builds.
const double releaseTracesSampleRate = 0.1;

/// The DSN passed with `--dart-define` (see the README), or '' without it.
const String sentryDsn = String.fromEnvironment('SENTRY_DSN');

/// Sets the Sentry options for the build mode.
///
/// [dsn] defaults to `SENTRY_DSN` from `--dart-define`. Without it the DSN
/// is '', which keeps the SDK off: tests and builds without the key send
/// nothing. It must never stay null, because the SDK then throws before the
/// app starts. Errors, crashes and logs are on by default.
///
/// No personal data: monni holds the user's money, so IP addresses and
/// other default PII stay off.
void configureSentry(
  SentryFlutterOptions options, {
  required bool release,
  String dsn = sentryDsn,
}) {
  options
    ..dsn = dsn
    ..environment = release ? 'production' : 'debug'
    ..tracesSampleRate = release ? releaseTracesSampleRate : 1
    ..sendDefaultPii = false;
}
