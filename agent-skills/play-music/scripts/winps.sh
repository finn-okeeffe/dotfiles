#!/usr/bin/env bash
# Run one of this skill's PowerShell scripts on Windows from WSL.
# Usage: winps.sh [--ps5] <script.ps1> [arguments...]
#   --ps5  use Windows PowerShell 5.1 (needed for WinRT, e.g. media-sessions.ps1)
# The script is copied to %LOCALAPPDATA%\Temp\play-music-skill first, because
# PowerShell can stop at a security prompt when given a \\wsl.localhost path.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
exe="/mnt/c/Program Files/PowerShell/7/pwsh.exe"
if [[ "${1:-}" == "--ps5" ]]; then
  exe="/mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe"
  shift
fi
script="${1:?usage: winps.sh [--ps5] <script.ps1> [arguments...]}"
shift
[[ "$script" == /* ]] || script="$here/$script"
local_app="$("/mnt/c/Program Files/PowerShell/7/pwsh.exe" -NoProfile -NonInteractive -Command '$env:LOCALAPPDATA' < /dev/null | tr -d '\r')"
win_dir="$local_app\\Temp\\play-music-skill"
wsl_dir="$(wslpath -u "$win_dir")"
mkdir -p "$wsl_dir"
cp "$script" "$wsl_dir/"
"$exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$win_dir\\$(basename "$script")" "$@" < /dev/null | tr -d '\r'
