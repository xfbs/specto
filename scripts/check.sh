#!/usr/bin/env bash
set -euo pipefail

if ! command -v cargo-deny >/dev/null; then
  cargo install --locked cargo-deny
fi

# keep these in sync with what the CI tests.
cargo fmt --all --check
cargo deny check
cargo clippy --workspace --all-targets -- -D warnings
cargo clippy -p specto-android --all-targets --target aarch64-linux-android -- -D warnings
