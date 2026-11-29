#!/usr/bin/env bash
# Install the hosted test release on a test phone, preserving the app's data.
set -euo pipefail
cd "$(dirname "$0")/.."

sdk_root=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}
if [[ -z "$sdk_root" && -f android/local.properties ]]; then
  sdk_root=$(sed -n 's/^sdk\.dir=//p' android/local.properties)
fi
adb_bin=${sdk_root:+$sdk_root/platform-tools/adb}
[[ -x "$adb_bin" ]] || adb_bin=adb
if [[ $# -gt 0 ]]; then export ANDROID_SERIAL="$1"; fi
# ADB selects the sole authorized phone by default. With several, pass its serial.
"$adb_bin" get-state | grep -qx device

if [[ -z "${ANDROID_SIGNING_PROPERTIES:-}" && ! -f android/key.properties ]]; then
  # This project's previous sideloaded test release used this local test key.
  test_key="$HOME/.android/debug.keystore"
  [[ -r "$test_key" ]] || { echo 'Set ANDROID_SIGNING_PROPERTIES to the test release signing file.' >&2; exit 1; }
  signing_file=$(mktemp)
  trap 'rm -f "$signing_file"' EXIT
  printf 'storeFile=%s\nstorePassword=android\nkeyAlias=androiddebugkey\nkeyPassword=android\n' "$test_key" > "$signing_file"
  export ANDROID_SIGNING_PROPERTIES="$signing_file"
fi

flutter build apk --release \
  --dart-define-from-file=config/remote-test.android.json
apk=build/app/outputs/flutter-apk/app-release.apk

"$adb_bin" install -r "$apk"
"$adb_bin" shell am start -W -n com.example.allergy_scanner/.MainActivity
