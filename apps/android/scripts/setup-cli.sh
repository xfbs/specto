#!/usr/bin/env bash
# Installs the Android CLI, the android command, into ~/.local/bin or the folder given. It does
# what Google's install script does, except that it leaves the shell's profile alone.
#
#   apps/android/scripts/setup-cli.sh                  into ~/.local/bin
#   apps/android/scripts/setup-cli.sh /usr/local/bin   somewhere else
#
# Running it again updates the CLI to the latest version.
set -euo pipefail

dir=${1:-$HOME/.local/bin}

case "$(uname -s) $(uname -m)" in
  "Linux x86_64") platform=linux_x86_64 ;;
  "Linux aarch64") platform=linux_arm64 ;;
  "Darwin x86_64") platform=darwin_x86_64 ;;
  "Darwin arm64") platform=darwin_arm64 ;;
  *) echo "there is no Android CLI for $(uname -s) on $(uname -m)" >&2; exit 1 ;;
esac

mkdir -p "$dir"
download=$(mktemp)
trap 'rm -f "$download"' EXIT
curl -fsSL -o "$download" "https://dl.google.com/android/cli/latest/$platform/android"
chmod +x "$download"
mv "$download" "$dir/android"

# The first run unpacks the rest of the tool.
ANDROID_CLI_FRESH_INSTALL=1 "$dir/android" >/dev/null

echo "Installed $dir/android"
if [[ ":$PATH:" != *":$dir:"* ]]; then
  echo "$dir isn't on PATH yet: add it in the shell's profile."
fi
