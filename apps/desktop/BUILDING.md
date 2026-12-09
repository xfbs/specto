# Building the desktop app

## Prerequisites

- [rustup](https://rustup.rs). It installs the Rust version that
  `rust-toolchain.toml` names on first use. Without rustup, Rust 1.92 or newer
  works too
- GTK 4.14 or newer and libadwaita 1.6 or newer, with their development files

A script installs GTK, libadwaita and the tools the tests use, on Fedora,
Debian 13 and newer, Ubuntu 25.04 and newer, and macOS with
[Homebrew](https://brew.sh). It asks for the password for sudo on Linux. From
the repository root:

```sh
apps/desktop/scripts/setup.sh
```

It runs `scripts/setup.sh`, which installs what building needs, and adds what
the UI checks need on Linux. On another system, install the packages the two
scripts list.

On macOS, the app's translations go through the gettext library from Homebrew.
Set this in the shell's profile, so the build finds it:

```sh
export GETTEXT_DIR="$(brew --prefix gettext)"
```

## Build and run

From the repository root:

```sh
cargo build --release -p specto-desktop
target/release/specto-gtk                 # start page
target/release/specto-gtk file.pdf        # open a file
target/release/specto-gtk a.pdf b.pdf     # one window per file
```

While working on it, build and start it in one step:

```sh
cargo run -p specto-desktop -- file.pdf
```

A debug build is fine for this, because the libraries that do the rendering are
optimized in debug builds too.

## Flatpak

```sh
packaging/flatpak/build.sh
flatpak run net.xfbs.specto
```

This builds the app in a sandbox and installs it for the current user. What it
needs and what it does is in
[packaging/README.md](../../packaging/README.md).

## Tests

```sh
# the shared crates (rust unit tests)
cargo test --workspace

# ui tests for the app, Linux only
apps/desktop/test-ui/run.sh python3 -I apps/desktop/test-ui/check.py
```

The second command runs the app in a headless compositor and needs a few more
packages. [TESTING.md](TESTING.md) describes it, along with the checks that
need a person.

## Translations

Text shown to people goes through the functions in `src/i18n.rs`. The comment
at the top of that file says how to write such strings. After changing any,
update the template that translations start from:

```sh
apps/desktop/po/update-pot.sh
```

The script needs GNU gettext 0.24 or newer. CI fails when the template isn't
what the script writes.

A translation is a file in `po/` named after its language, such as `nl.po` for
Dutch. Translations are made on Crowdin, which gets the template from the
repository and brings the translations up to date with it (see the
[README](../../README.md#translations)). Only the `.po` files belong in the
repository. The compiled `.mo` files are built from them.

The app looks for its translations in `share/locale` next to the `bin`
directory it runs from. The Flatpak build puts them there. To try a
translation with a build from the source tree, install the translations next
to it and ask for the language:

```sh
apps/desktop/po/install.sh target/share/locale
LANGUAGE=nl cargo run -p specto-desktop
```

This needs a system language other than plain C, which has no translations.
