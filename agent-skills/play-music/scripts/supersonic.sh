#!/usr/bin/env bash
# Control Finn's running Supersonic app (his Jellyfin music library) from WSL.
# Usage:
#   supersonic.sh play-playlist <id> [-shuffle] [-first-track N]
#   supersonic.sh play-album <id> [-shuffle] [-first-track N]
#   supersonic.sh play-track <id>
#   supersonic.sh <other Supersonic flags>, e.g. -play, -pause, -next, -current-track,
#                 -search-playlist "e", -search-album "name", -search-track "name", -volume 60
set -euo pipefail
exe="/mnt/c/Program Files/Supersonic/Supersonic.exe"
case "${1:-}" in
  play-playlist | play-album | play-track)
    kind="$1"
    id="${2:?missing ID}"
    shift 2
    # When stdin is not a terminal, Supersonic takes the ID from stdin and ignores it
    # on the command line, so pipe it in.
    printf '%s\n' "$id" | timeout 20 "$exe" "$@" "-${kind}-by-id" | tr -d '\r'
    ;;
  "")
    sed -n '2,9p' "$0" >&2
    exit 2
    ;;
  *)
    timeout 20 "$exe" "$@" < /dev/null | tr -d '\r'
    ;;
esac
