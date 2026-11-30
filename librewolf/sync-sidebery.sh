#!/usr/bin/env bash
# Push sidebery-gruvbox.css from this repo into the running Sidebery.
#
# Sidebery stores its styles in extension storage, so editing the file in
# the repo is not enough — it has to be pushed into the browser. This script
# does the whole cycle:
#
#   1. restart LibreWolf with --marionette (needed to write extension storage)
#   2. push the stylesheet into both storage backends
#   3. restart LibreWolf normally, so no automation is attached
#
# Usage:  ./sync-sidebery.sh [--shot out.png]
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="${LIBREWOLF_BIN:-/usr/share/librewolf/librewolf}"
MARIONETTE_PORT=2828

echo "==> restarting LibreWolf with marionette"
pkill -TERM -x librewolf 2>/dev/null || true
sleep 4
MOZ_REMOTE_ALLOW_SYSTEM_ACCESS=1 setsid "$BIN" --no-remote --marionette >/tmp/librewolf-sync.log 2>&1 &

for _ in $(seq 1 20); do
  ss -tln 2>/dev/null | grep -q ":${MARIONETTE_PORT:-2828}" && break
  sleep 2
done
sleep 3

echo "==> pushing sidebery-gruvbox.css"
python3 "$REPO_DIR/sync-sidebery.py" "$@"

echo "==> restarting LibreWolf clean"
pkill -TERM -x librewolf 2>/dev/null || true
sleep 4
setsid "$BIN" >/dev/null 2>&1 &
sleep 3
echo "==> done"
