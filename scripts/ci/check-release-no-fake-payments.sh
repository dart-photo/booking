#!/usr/bin/env bash
# be#25: a release APK built without --dart-define must not contain the fake
# transfer UI. Usage: check-release-no-fake-payments.sh <app-release.apk>
set -euo pipefail
apk="${1:?usage: $0 <apk>}"
so=$(mktemp)
strs=$(mktemp)
trap 'rm -f "$so" "$strs"' EXIT
unzip -p "$apk" lib/arm64-v8a/libapp.so > "$so"
[ -s "$so" ] || { echo "::error::libapp.so not found in $apk"; exit 2; }
strings "$so" > "$strs"
# Sanity: the snapshot keeps class names (no --obfuscate), so a class that is
# certainly used must be found, or the check below proves nothing.
grep -Fq 'QrCheckoutView' "$strs" || { echo "::error::sanity class missing; is the build obfuscated?"; exit 2; }
if grep -Fq 'FakeTransferSheet' "$strs"; then
  echo "::error::release build contains FakeTransferSheet (be#25)"; exit 1
fi
echo "release build has no fake payment UI"
