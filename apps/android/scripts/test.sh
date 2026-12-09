#!/usr/bin/env bash
# Runs the Android app's unit tests (of its Rust code on this machine, then of its Kotlin code),
# then its UI tests on the phone and the tablet emulator that setup.sh creates. Emulators that
# aren't running yet are started without a window, and stopped again at the end.
#
#   apps/android/scripts/test.sh              unit tests and UI tests
#   apps/android/scripts/test.sh --unit-only  only the unit tests
#
# The UI tests install and then remove the app on every connected device, so the script stops
# when a device other than the two emulators is connected.
set -euo pipefail
cd "$(dirname "$0")/.."

ui=1
case "${1:-}" in
  "") ;;
  --unit-only) ui=0 ;;
  *) echo "usage: $0 [--unit-only]" >&2; exit 2 ;;
esac

avds=(medium_phone medium_tablet)

# The emulators run the host's architecture.
abis=arm64-v8a
[[ "$(uname -m)" == x86_64 ]] && abis=x86_64

cargo test -p specto-android
./gradlew testDebugUnitTest
((ui)) || exit 0

# The name of the emulator with the serial [serial], or nothing for a device that isn't one.
avd_name() {
  [[ "$1" == emulator-* ]] && adb -s "$1" emu avd name 2>/dev/null | head -1 | tr -d '\r'
}

running() {
  adb devices | awk 'NR > 1 && $2 == "device" { print $1 }'
}

for serial in $(running); do
  name=$(avd_name "$serial" || true)
  if [[ ! " ${avds[*]} " == *" $name "* ]]; then
    echo "$serial is connected, and the UI tests would install the app on it and remove it" >&2
    echo "again. Disconnect it or stop it, then run this again." >&2
    exit 1
  fi
done

started=()
stop_started() {
  for avd in "${started[@]}"; do android emulator stop "$avd" >/dev/null || true; done
}
trap stop_started EXIT

for avd in "${avds[@]}"; do
  up=0
  for serial in $(running); do
    [[ "$(avd_name "$serial")" == "$avd" ]] && up=1
  done
  if ((!up)); then
    echo "Starting $avd"
    # Its progress goes over one line again and again, which is noise in a log.
    android emulator start --headless "$avd" >/dev/null || true
    started+=("$avd")
  fi
done

# The start command now and then gives up waiting even though the emulator came up, when
# something else restarts adb meanwhile. So wait here until both have booted.
booted() {
  local count=0
  for serial in $(running); do
    [[ "$(adb -s "$serial" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == 1 ]] &&
      count=$((count + 1))
  done
  ((count == ${#avds[@]}))
}
for _ in $(seq 180); do
  booted && break
  sleep 1
done
booted || {
  echo "the emulators didn't start: see android emulator list --long" >&2
  exit 1
}

./gradlew connectedDebugAndroidTest -Pspecto.abis="$abis"
echo "Report: apps/android/build/reports/androidTests/connected/debug/index.html"
