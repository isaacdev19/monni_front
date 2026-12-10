#!/usr/bin/env bash
# Builds a release of monni and uploads its debug symbols to Sentry.
#
#   app/tool/build_release.sh android   -> build/app/outputs/bundle/release/
#   app/tool/build_release.sh ios       -> build/ios/ipa/ (or an unsigned
#                                          build/ios/iphoneos/Runner.app)
#
# Needs app/sentry.json (the DSN, see README.md) and SENTRY_AUTH_TOKEN in the
# environment. Android also needs app/android/key.properties with the upload
# key, so a bundle for Play is never signed with the debug key. The release is named monni@<version>, the same for the app and
# for the uploaded symbols, so Sentry can match them.
set -euo pipefail
cd "$(dirname "$0")/.."

platform=${1:-}
if [[ $platform != android && $platform != ios ]]; then
  echo "Usage: app/tool/build_release.sh android|ios" >&2
  exit 1
fi
if [[ ! -f sentry.json ]]; then
  echo "Missing app/sentry.json with the Sentry DSN (see README.md)" >&2
  exit 1
fi
if [[ -z ${SENTRY_AUTH_TOKEN:-} ]]; then
  echo "SENTRY_AUTH_TOKEN is not set (see README.md)" >&2
  exit 1
fi
if [[ $platform == android && ! -f android/key.properties ]]; then
  echo "Missing app/android/key.properties with the upload key (see README.md)" >&2
  exit 1
fi

export PUB_HOSTED_URL=https://pub.dev

version=$(sed -n 's/^version: *//p' pubspec.yaml)
export SENTRY_RELEASE="monni@$version"
export SENTRY_DIST="${version##*+}"

# Clear the symbols of an earlier build so only this one's are uploaded.
rm -rf build/symbols build/app/obfuscation.map.json

build_args=(
  --release
  --dart-define-from-file=sentry.json
  --dart-define=SENTRY_RELEASE="$SENTRY_RELEASE"
  --dart-define=SENTRY_DIST="$SENTRY_DIST"
  --obfuscate
  --split-debug-info=build/symbols
  --extra-gen-snapshot-options=--save-obfuscation-map=build/app/obfuscation.map.json
)

if [[ $platform == android ]]; then
  flutter build appbundle "${build_args[@]}"
  bundle=build/app/outputs/bundle/release/app-release.aab
  signer=$(keytool -J-Duser.language=en -printcert -jarfile "$bundle")
  if [[ -z $signer || $signer == *"CN=Android Debug"* ]]; then
    echo "$bundle is not signed with the upload key" >&2
    exit 1
  fi
  echo "Signed with the upload key:"
  grep -E 'Owner:|SHA256:' <<<"$signer"
elif security find-identity -v -p codesigning | grep -q 'Apple Distribution'; then
  flutter build ipa "${build_args[@]}"
else
  echo "No Apple Distribution certificate: building without code signing." >&2
  flutter build ios --no-codesign "${build_args[@]}"
fi

dart run sentry_dart_plugin
echo "Uploaded the debug symbols for $SENTRY_RELEASE ($platform)."
