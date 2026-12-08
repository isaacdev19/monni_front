#!/usr/bin/env bash
# Generates the app icon and the native splash from app/branding/.
# Commit the files it changes in android/ and ios/.
set -euo pipefail
cd "$(dirname "$0")/.."

for image in icon icon_foreground splash_logo; do
  if [[ ! -f "branding/$image.png" ]]; then
    echo "Missing app/branding/$image.png (see README.md)" >&2
    exit 1
  fi
done

res=android/app/src/main/res
icons=ios/Runner/Assets.xcassets/AppIcon.appiconset
project=ios/Runner.xcodeproj/project.pbxproj
plist=ios/Runner/Info.plist

# The generators also touch these three, and none of it is wanted: an invalid
# build setting in the Xcode project, icon sizes older than iOS 15, and an
# Info.plist indented again.
backup=$(mktemp -d)
restore() {
  cp "$backup/project.pbxproj" "$project"
  cp "$backup/Contents.json" "$icons/Contents.json"
  cp "$backup/Info.plist" "$plist"
  rm -rf "$backup"
}
cp "$project" "$icons/Contents.json" "$plist" "$backup"
trap restore EXIT

# Not a dev dependency: it needs an older cli_util than melos.
dart pub global activate flutter_launcher_icons 0.14.4
dart pub global run flutter_launcher_icons -f flutter_launcher_icons.yaml
rm -f "$icons"/Icon-App-{50x50,57x57,72x72}@*.png

dart run flutter_native_splash:create
# Flutter's default, white. It would win over drawable/ on Android 7 to 11.
rm -rf "$res/drawable-v21"
