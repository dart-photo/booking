#!/usr/bin/env bash
# Makes the local backend reachable at 127.0.0.1 on every connected Android device: AVD, Genymotion,
# USB or Wi-Fi phone. `adb reverse` forwards the device's own ports to this Mac, so the app uses the
# same hosts (127.0.0.1) everywhere and booking-be's `docker compose up` needs no BIND_ADDR.
# Ports of booking-be's compose stack: Auth emulator 9099, API 8787, MinIO 9000 (uploads).
# Usage: scripts/adb-reverse.sh [serial]   (default: every device in state "device")
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$ROOT/scripts/bin/_jvm-env.sh"
ADB="$ANDROID_HOME/platform-tools/adb"
[ -x "$ADB" ] || ADB=adb
PORTS=(9099 8787 9000)

if [ $# -gt 0 ]; then
  SERIALS=("$1")
else
  SERIALS=()
  while read -r serial state _; do
    [ "$state" = device ] && SERIALS+=("$serial")
  done < <("$ADB" devices | tail -n +2)
fi
[ ${#SERIALS[@]} -gt 0 ] || { echo "No Android device connected (adb devices)."; exit 0; }

for s in "${SERIALS[@]}"; do
  for p in "${PORTS[@]}"; do "$ADB" -s "$s" reverse "tcp:$p" "tcp:$p" >/dev/null; done
  echo "adb reverse ${PORTS[*]} -> $s"
done
