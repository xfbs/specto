#!/usr/bin/env bash
# Installs the system packages that building Specto and running its Rust tests need.
set -euo pipefail

# Check that Rust is installed
if ! command -v cargo >/dev/null; then
  echo
  echo "Rust is missing: install it with rustup, from https://rustup.rs"
fi

# Runs a command as root. Containers, such as CI's, already run as root and often lack sudo.
as_root() {
  if ((EUID == 0)); then "$@"; else sudo "$@"; fi
}

fedora() {
  local packages=(
    gcc pkgconf-pkg-config git curl
    gtk4-devel libadwaita-devel
    # qpdf checks the files specto-write saves.
    qpdf
    # xgettext and diff, for the check of the desktop app's translation template.
    gettext diffutils
  )
  as_root dnf install -y --setopt=install_weak_deps=False "${packages[@]}"
}

debian() {
  # The same as for Fedora, under Debian's names.
  local packages=(
    gcc pkg-config git curl ca-certificates
    libgtk-4-dev libadwaita-1-dev
    qpdf gettext diffutils
  )
  as_root apt-get update
  as_root env DEBIAN_FRONTEND=noninteractive \
    apt-get install -y --no-install-recommends "${packages[@]}"
}

macos() {
  command -v brew >/dev/null || {
    echo "Homebrew is needed: see https://brew.sh" >&2
    exit 1
  }
  # The icon theme, for the icons in the header bar and sidebar.
  brew install pkgconf gtk4 libadwaita adwaita-icon-theme gettext qpdf
  echo
  echo "The build finds gettext through GETTEXT_DIR. Set it in the shell's profile:"
  echo "  export GETTEXT_DIR=\"$(brew --prefix gettext)\""
}

if [[ "$(uname -s)" == Darwin ]]; then
  macos
elif [[ -r /etc/os-release ]]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  case " $ID ${ID_LIKE:-} " in
    *" fedora "*) fedora ;;
    *" debian "* | *" ubuntu "*) debian ;;
    *) echo "unknown distribution $ID: install the packages listed in $0 by hand" >&2; exit 1 ;;
  esac
else
  echo "unknown system: install the packages listed in $0 by hand" >&2
  exit 1
fi

