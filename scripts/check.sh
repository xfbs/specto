#!/usr/bin/env bash
set -euo pipefail

if ! command -v cargo-deny >/dev/null; then
  cargo install --locked cargo-deny
fi

cargo fmt --check
cargo deny check
cargo clippy
