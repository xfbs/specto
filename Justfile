# list just targets
list:
  @just --list

# install dependencies for specto (core crates)
setup:
  ./scripts/setup.sh

# run checks
check:
  ./scripts/check.sh

# run unit tests for core crates (just desktop test for the desktop app)
test:
  cargo test --workspace --exclude specto-desktop

# run command for android app
android *command:
  just -d apps/android {{command}}

# run command for desktop app
desktop *command:
  just -d apps/desktop {{command}}

# format the rust and kotlin code
format:
  cargo fmt --all
  just android format
