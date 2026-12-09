#!/usr/bin/env bash
# Installs what building and testing the Android app needs: the system packages (with
# scripts/setup.sh at the root of the repository), and with the Android CLI the SDK platform and
# NDK that build.gradle.kts names, the Rust targets and cargo-ndk, and a phone and a tablet
# emulator for the UI tests.
#
#   apps/android/scripts/setup.sh             all of it
#   apps/android/scripts/setup.sh --no-avds   without the emulators
#
# Running it again installs only what is missing.
set -euo pipefail
cd "$(dirname "$0")/.."

avds=1
case "${1:-}" in
  "") ;;
  --no-avds) avds=0 ;;
  *) echo "usage: $0 [--no-avds]" >&2; exit 2 ;;
esac

# Checked first, so that nothing is installed when the rest can't be.
command -v android >/dev/null || {
  echo "The Android CLI (the android command) is needed. Install it as described at" >&2
  echo "https://developer.android.com/tools/agents/android-cli/download and run this again." >&2
  exit 1
}

../../scripts/setup.sh

command -v rustup >/dev/null || {
  echo "rustup is needed: install it from https://rustup.rs and run this again." >&2
  exit 1
}

# The versions build.gradle.kts asks for. compileSdk is written as
# `release(36) { minorApiLevel = 1 }`, which is the package platforms/android-36.1.
gradle=build.gradle.kts
compile_major=$(sed -n 's/.*version = release(\([0-9]*\)).*/\1/p' "$gradle")
compile_minor=$(sed -n 's/.*minorApiLevel = \([0-9]*\).*/\1/p' "$gradle")
ndk=$(sed -n 's/.*ndkVersion = "\([^"]*\)".*/\1/p' "$gradle")
if [[ -z "$compile_major" || -z "$ndk" ]]; then
  echo "couldn't read compileSdk or ndkVersion from $gradle" >&2
  exit 1
fi
platform=android-$compile_major${compile_minor:+.$compile_minor}

echo "SDK packages: platforms/$platform, ndk/$ndk"
android sdk install platform-tools emulator "platforms/$platform" "ndk/$ndk"

# Rust: the target for phones, and the one for emulators on this machine if it differs.
targets=(aarch64-linux-android)
[[ "$(uname -m)" == x86_64 ]] && targets+=(x86_64-linux-android)
rustup target add "${targets[@]}"
command -v cargo-ndk >/dev/null || cargo install cargo-ndk --locked

if ((avds)); then
  # The UI tests run on a phone and on a tablet. The tool picks the system image for the
  # profile, and the images are in English, which the UI tests need.
  existing=$(android emulator list)
  for profile in medium_phone medium_tablet; do
    if grep -qx "$profile" <<<"$existing"; then
      echo "emulator $profile: already there"
    else
      android emulator create "$profile"
    fi
  done
fi

echo
echo "Done."
if [[ "$(uname -m)" == x86_64 ]]; then
  echo "Emulators here are x86_64: build for them with -Pspecto.abis=x86_64."
fi
