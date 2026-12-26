#!/usr/bin/env bash
# Usage: trim-flutter-sdk.sh <flutter root>
# Removes what `flutter analyze` and `flutter test` never read: the engine builds for devices and
# the web SDK. Only for CI caches: a trimmed SDK cannot build an app.
set -euo pipefail
cache="${1:?flutter root}/bin/cache"
engine="$cache/artifacts/engine"
[ -d "$engine/common" ] || { echo "no Flutter engine artifacts in $engine" >&2; exit 1; }
case "$(uname -s)" in Darwin) host=darwin-x64 ;; *) host=linux-x64 ;; esac
find "$engine" -mindepth 1 -maxdepth 1 ! -name common ! -name "$host" -exec rm -rf {} +
rm -rf "$cache/flutter_web_sdk"
