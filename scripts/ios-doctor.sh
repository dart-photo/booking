#!/usr/bin/env bash
# Checks that this Mac can build and run the Flutter app on iOS (#420).
# Prints ✅ / ⚠️ / ❌ per line and exits non-zero on any ❌.
#
#   scripts/ios-doctor.sh
#
# Run it in a normal terminal (real HOME): Xcode keeps its state in ~/Library.
# Plugins come through Swift Package Manager (Flutter's default since 3.4x; every plugin the app
# uses ships a Package.swift), so CocoaPods is not needed and there is no ios/Podfile.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/app_flutter"
IOS="$APP/ios"
FLUTTER="$ROOT/.flutter/bin/flutter"
[ -x "$FLUTTER" ] || FLUTTER="$(command -v flutter || true)"

fail=0
ok()   { printf '✅ %s\n' "$1"; }
warn() { printf '⚠️  %s\n' "$1"; }
bad()  { printf '❌ %s\n' "$1"; fail=1; }

# ── Toolchain ───────────────────────────────────────────────────────
if [ "$(uname -s)" != "Darwin" ]; then
  bad "iOS builds need macOS (this is $(uname -s))"
fi

dev_dir="$(xcode-select -p 2>/dev/null || true)"
if [[ "$dev_dir" == *CommandLineTools* || -z "$dev_dir" ]]; then
  bad "Xcode is not selected (xcode-select -p: ${dev_dir:-none}); install Xcode, then: sudo xcode-select -s /Applications/Xcode.app"
elif xv="$(xcodebuild -version 2>/dev/null | head -1)" && [ -n "$xv" ]; then
  ok "$xv ($dev_dir)"
else
  bad "xcodebuild does not run; open Xcode once and accept the license (sudo xcodebuild -license accept)"
fi

if runtimes="$(xcrun simctl list runtimes 2>/dev/null | grep -E '^iOS ' | grep -v unavailable)" && [ -n "$runtimes" ]; then
  ok "iOS Simulator runtime: $(printf '%s\n' "$runtimes" | tail -1 | cut -d' ' -f1-2)"
else
  bad "no iOS Simulator runtime; Xcode → Settings → Components, or: xcodebuild -downloadPlatform iOS"
fi

if [ -z "$FLUTTER" ]; then
  bad "flutter not found; run scripts/install-flutter.sh"
elif "$FLUTTER" config --list 2>/dev/null | grep -q 'enable-swift-package-manager: false'; then
  bad "Swift Package Manager is disabled; run: flutter config --enable-swift-package-manager"
else
  ok "Swift Package Manager is enabled"
fi

# ── Plugins: every iOS plugin must be a Swift package (no CocoaPods) ─
deps="$APP/.flutter-plugins-dependencies"
if [ ! -f "$deps" ]; then
  warn "no .flutter-plugins-dependencies yet; run flutter pub get in app_flutter/ and re-run"
else
  missing="$(python3 - "$deps" <<'PY'
import json, os, sys
plugins = json.load(open(sys.argv[1]))["plugins"].get("ios", [])
out = []
for p in plugins:
    if not p.get("native_build", True):
        continue
    found = any(
        os.path.isfile(os.path.join(p["path"], d, p["name"], "Package.swift"))
        for d in ("ios", "darwin")
    )
    if not found:
        out.append(p["name"])
print(" ".join(out))
PY
)"
  if [ -n "$missing" ]; then
    bad "plugins without a Swift package (they would need CocoaPods): $missing"
  else
    ok "every iOS plugin is a Swift package"
  fi
fi
if [ -f "$IOS/Podfile" ]; then
  warn "ios/Podfile exists but no plugin needs CocoaPods; run pod deintegrate in ios/ and delete it"
fi

# ── Secrets and Firebase config (gitignored, per machine) ───────────
secrets="$IOS/Flutter/Secrets.xcconfig"
example="$IOS/Flutter/Secrets.xcconfig.example"
if [ ! -f "$secrets" ]; then
  bad "ios/Flutter/Secrets.xcconfig is missing; cp ios/Flutter/Secrets.xcconfig.example ios/Flutter/Secrets.xcconfig and fill it in"
else
  ok_secrets=1
  while IFS= read -r key; do
    value="$(grep -E "^${key}[[:space:]]*=" "$secrets" | tail -1 | sed -E 's/^[^=]*=[[:space:]]*//; s/[[:space:]]*$//')"
    if [ "$key" = "DEVELOPMENT_TEAM" ]; then
      [ -n "$value" ] || warn "DEVELOPMENT_TEAM is empty: fine for the Simulator, needed for an iPhone or TestFlight"
    elif [ -z "$value" ] || [[ "$value" == *REPLACE_ME* ]]; then
      bad "Secrets.xcconfig: $key is not set"; ok_secrets=0
    fi
  done < <(grep -oE '^[A-Z_]+' "$example")
  [ "$ok_secrets" = 1 ] && ok "Secrets.xcconfig has every value"
fi

if [ -f "$IOS/Runner/GoogleService-Info.plist" ]; then
  ok "ios/Runner/GoogleService-Info.plist"
else
  bad "ios/Runner/GoogleService-Info.plist is missing; download it from the Firebase console (iOS app com.thanhbk.photobooking)"
fi

options="$APP/lib/firebase_options.dart"
if [ -f "$options" ] && grep -qE 'TargetPlatform\.iOS|static const FirebaseOptions ios' "$options"; then
  ok "lib/firebase_options.dart has an iOS case"
else
  bad "lib/firebase_options.dart has no iOS case; run: flutterfire configure --platforms=android,ios"
fi

if [ "$fail" = 0 ]; then
  echo "iOS doctor: ready. Next: flutter run -d \"iPhone 16\" --dart-define=BASE_URL=http://127.0.0.1:8787 --dart-define=USE_EMULATORS=true"
else
  echo "iOS doctor: fix the ❌ lines above."
fi
exit "$fail"
