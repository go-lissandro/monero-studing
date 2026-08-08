#!/usr/bin/env bash
# Runs the bats test suite for the installer renderer.
# Usage: ./scripts/test.sh   (from the project root)
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

BATS=""
for candidate in "$HOME/.local/bin/bats" "$(command -v bats 2>/dev/null || true)"; do
  if [[ -n "$candidate" && -x "$candidate" ]]; then BATS="$candidate"; break; fi
done
if [[ -z "$BATS" ]]; then
  echo "ERROR: bats not found. Install it:"
  echo "  sudo apt install bats        # Debian/Ubuntu"
  echo "  ./scripts/install_bats.sh    # or user-local install"
  exit 1
fi

exec "$BATS" tests/*.bats