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

LOG="$(mktemp -t librewolf-sync.XXXXXX.log)"

stop_browser() {
  pkill -TERM -x librewolf 2>/dev/null || true
  for _ in $(seq 1 30); do
    pgrep -x librewolf >/dev/null || return 0
    sleep 0.5
  done
  echo "LibreWolf did not shut down" >&2
  return 1
}

restart_clean() {
  echo "==> restarting LibreWolf clean"
  stop_browser || return 1
  setsid "$BIN" >/dev/null 2>&1 &
  sleep 3
}

echo "==> restarting LibreWolf with marionette"
stop_browser
# from here on, never leave the browser under automation, even on failure
trap restart_clean EXIT
MOZ_REMOTE_ALLOW_SYSTEM_ACCESS=1 setsid "$BIN" --no-remote --marionette >"$LOG" 2>&1 &

up=0
for _ in $(seq 1 20); do
  if ss -tlnH "sport = :$MARIONETTE_PORT" 2>/dev/null | grep -q .; then up=1; break; fi
  sleep 2
done
if [[ "$up" != 1 ]]; then
  echo "marionette did not come up, see $LOG" >&2
  exit 1
fi
sleep 3

echo "==> pushing sidebery-gruvbox.css"
python3 "$REPO_DIR/sync-sidebery.py" "$@"
