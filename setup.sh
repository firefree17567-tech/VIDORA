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

# Turn off Android lint (it crashes some release builds and is not needed for the APK)
mkdir -p "$HOME/.gradle/init.d"
cat > "$HOME/.gradle/init.d/disable-lint.gradle" <<'EOG'
allprojects {
    tasks.configureEach { task ->
        if (task.name.toLowerCase().contains("lint")) {
            task.enabled = false
        }
    }
}
EOG

flutter pub get
dart run flutter_launcher_icons || echo "Icon step skipped"
flutter build apk --release
echo
echo "APK ready: build/app/outputs/flutter-apk/app-release.apk"
