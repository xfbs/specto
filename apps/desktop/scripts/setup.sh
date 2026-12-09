#!/usr/bin/env bash
# Installs what building and testing the desktop app needs: the system packages (with
# scripts/setup.sh at the root of the repository), and on Linux what the UI checks in test-ui
# need. Those are a compositor, a session bus, gdbus, Python with GObject and software OpenGL,
# the en_US.UTF-8 locale for the check of the translations, and Poppler to read the files the
# app saves and prints.
#
# The UI checks run only on Linux, so on macOS this does what scripts/setup.sh does. Running it
# again is harmless.
set -euo pipefail
cd "$(dirname "$0")/.."

../../scripts/setup.sh

# Runs a command as root. Containers, such as CI's, already run as root and often lack sudo.
as_root() {
  if ((EUID == 0)); then "$@"; else sudo "$@"; fi
}

fedora() {
  as_root dnf install -y --setopt=install_weak_deps=False \
    mutter dbus-daemon glib2 python3 python3-gobject mesa-dri-drivers \
    glibc-langpack-en poppler-utils
}

debian() {
  as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    mutter dbus libglib2.0-bin python3 python3-gi libgl1-mesa-dri \
    locales poppler-utils
  if ! locale -a | grep -qx 'en_US.utf8'; then
    # Debian builds the locales listed in /etc/locale.gen, Ubuntu those it is asked for.
    if grep -q '^# *en_US.UTF-8 UTF-8' /etc/locale.gen 2>/dev/null; then
      as_root sed -i 's/^# *\(en_US.UTF-8 UTF-8\)/\1/' /etc/locale.gen
      as_root locale-gen
    else
      as_root locale-gen en_US.UTF-8
    fi
  fi
}

# scripts/setup.sh has already stopped on systems it doesn't know.
if [[ "$(uname -s)" == Linux ]]; then
  . /etc/os-release
  case " $ID ${ID_LIKE:-} " in
    *" fedora "*) fedora ;;
    *" debian "* | *" ubuntu "*) debian ;;
  esac
fi
