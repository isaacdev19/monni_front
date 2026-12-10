# app

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## App id

The Android `applicationId` and the iOS bundle id are `com.kubotech.monni`
(`com.kubotech.monni.RunnerTests` for the iOS test target). The Kotlin package
of `MainActivity` matches the Android `namespace`, so both move together.

Never change the id after the first release: Google Play and the App Store tie
the published app to it, and a new id is a new app.

## App icon and splash

The sources are in `branding/`, exported from the Figma section 56:2073. They
are not Flutter assets, so they do not ship with the app.

| File | Size | Content |
|---|---|---|
| `icon.png` | 1024 x 1024 | Full icon, square corners |
| `icon_foreground.png` | 432 x 432, transparent | White "m" of the Android layer (108 dp at 4x) |
| `splash_logo.png` | 1152 x 1152, transparent | White "m" of the splash (288 dp at 4x) |

After changing one, run this and commit the result:

```bash
app/tool/generate_branding.sh
```

iOS caches the splash: delete the app from the device to see a new one.

## Error monitoring (Sentry)

The app reports crashes, errors, logs and traces to the Sentry project
`monni-64/monni-app`. The DSN is not in the repo: copy `sentry.example.json`
to `sentry.json` (ignored by git), paste the DSN from Sentry (Project
Settings > Client Keys) and pass it to Flutter:

```bash
flutter run --dart-define-from-file=sentry.json
```

Without the file the DSN is empty and the SDK stays off, so tests and plain
`flutter run` send nothing. Debug builds report to the `debug` environment with every trace;
release builds report to `production` with 10 % of traces. No personal data
(IP addresses and the like) is sent.

### Release builds

Release builds are obfuscated, so Sentry needs their debug symbols to show
readable stack traces. `tool/build_release.sh` builds the app and uploads
them in one go, with the release named `monni@<version>` (from `pubspec.yaml`).

It needs a Sentry auth token. Create one in Sentry (Settings > Auth Tokens >
Organization Token) and keep it out of the repo, in your shell or keychain:

```bash
export SENTRY_AUTH_TOKEN=<token>
```

Then, from the repo root:

```bash
app/tool/build_release.sh android
```

Use `ios` for iOS. Without an Apple Distribution certificate the script
builds without code signing, which is still enough to upload the symbols.
The upload tool downloads its own `sentry-cli` into `.dart_tool` on the first
run. Android JVM frames (R8) are not symbolicated yet: that needs the Sentry
Android Gradle plugin.
