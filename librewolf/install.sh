#!/usr/bin/env bash
# Symlink the LibreWolf chrome (userChrome.css/userContent.css/images) and user.js
# into the active profile, so this repo stays the single source of truth.
# Usage: ./install.sh
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROF_ROOT="${HOME}/.config/librewolf/librewolf"

# Prefer the Default= profile in the [Install...] section of profiles.ini.
PROFILE=""
if [[ -f "$PROF_ROOT/profiles.ini" ]]; then
  PROFILE=$(python3 - "$PROF_ROOT/profiles.ini" <<'PY'
import sys, configparser
c = configparser.RawConfigParser()
c.read(sys.argv[1])
for s in c.sections():
    if s.startswith("Install"):
        print(c[s].get("Default", ""))
        break
PY
)
fi
if [[ -z "$PROFILE" ]]; then
  PROFILE=$(python3 - "$PROF_ROOT/profiles.ini" <<'PY'
import sys, configparser
c = configparser.RawConfigParser()
c.read(sys.argv[1])
for s in c.sections():
    if s.startswith("Profile") and c[s].get("Default") == "1":
        print(c[s].get("Path", ""))
        break
PY
)
fi
PROF_DIR="$PROF_ROOT/$PROFILE"
[[ "$PROFILE" == /* ]] && PROF_DIR="$PROFILE"  # IsRelative=0
if [[ -z "$PROFILE" || ! -d "$PROF_DIR" ]]; then
  echo "Could not find a LibreWolf profile under $PROF_ROOT" >&2
  exit 1
fi

echo "Linking $REPO_DIR -> $PROF_DIR"
[[ -e "$PROF_DIR/chrome" && ! -L "$PROF_DIR/chrome" ]] && mv "$PROF_DIR/chrome" "$PROF_DIR/chrome.bak.$(date +%s)"
ln -sfn "$REPO_DIR/chrome" "$PROF_DIR/chrome"
[[ -e "$PROF_DIR/user.js" && ! -L "$PROF_DIR/user.js" ]] && mv "$PROF_DIR/user.js" "$PROF_DIR/user.js.bak.$(date +%s)"
ln -sfn "$REPO_DIR/user.js" "$PROF_DIR/user.js"
echo "Done. Restart LibreWolf to apply."
