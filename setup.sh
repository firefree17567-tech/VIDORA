#!/usr/bin/env bash
# One-time setup: generates the Android project around the VIDORA code, then builds the APK.
set -e
command -v flutter >/dev/null || { echo "Install Flutter first: https://docs.flutter.dev/get-started/install"; exit 1; }

flutter create --org com.vidora --project-name vidora --platforms android .
M=android/app/src/main/AndroidManifest.xml

# Permissions + app name
if ! grep -q "android.permission.INTERNET" "$M"; then
  sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <application#' "$M"
fi
sed -i 's#android:label="[^"]*"#android:label="VIDORA"#' "$M"
grep -q usesCleartextTraffic "$M" || sed -i 's#<application#<application android:usesCleartextTraffic="true"#' "$M"

flutter pub get
dart run flutter_launcher_icons || echo "Icon step skipped"
flutter build apk --release
echo
echo "APK ready: build/app/outputs/flutter-apk/app-release.apk"
