# Windows programs on PATH for WSL shells. Sourced by ~/.zshenv (every zsh) and
# ~/.bashrc, so keep it quick, POSIX and free of output.
#
# - wsl/bin holds `winget`, `pwsh` and other links that run the .exe without
#   its suffix.
# - The Windows folders let `pwsh.exe`, `winget.exe`, `cmd.exe` and so on work
#   even where WSL has not appended the Windows PATH, such as systemd services.
# - The per-user WindowsApps folder (winget, wt, wsl) is found once and cached,
#   as globbing /mnt/c/Users on every shell start is slow.

_wsl_add_path() {
  [ -d "$1" ] || return 0
  case ":$PATH:" in
    *":$1:"*) ;;
    *) PATH="$PATH:$1" ;;
  esac
}

if [ -d /mnt/c/Windows ]; then
  _wsl_add_path "$HOME/git/dotfiles/wsl/bin"
  _wsl_add_path "/mnt/c/Program Files/PowerShell/7"
  _wsl_add_path /mnt/c/Windows/System32
  _wsl_add_path /mnt/c/Windows/System32/WindowsPowerShell/v1.0
  _wsl_add_path /mnt/c/Windows

  _wsl_apps_cache="${XDG_CACHE_HOME:-$HOME/.cache}/wsl-windowsapps-dir"
  _wsl_apps=
  [ -r "$_wsl_apps_cache" ] && read -r _wsl_apps < "$_wsl_apps_cache"
  if [ -z "$_wsl_apps" ] || [ ! -d "$_wsl_apps" ]; then
    _wsl_apps=$(/bin/sh -c '
      for dir in /mnt/c/Users/*/AppData/Local/Microsoft/WindowsApps; do
        if [ -f "$dir/winget.exe" ] || [ -f "$dir/wsl.exe" ]; then
          echo "$dir"; break
        fi
      done')
    if [ -n "$_wsl_apps" ]; then
      mkdir -p "${_wsl_apps_cache%/*}" 2>/dev/null &&
        echo "$_wsl_apps" > "$_wsl_apps_cache" 2>/dev/null
    fi
  fi
  [ -n "$_wsl_apps" ] && _wsl_add_path "$_wsl_apps"
  unset _wsl_apps _wsl_apps_cache
fi

export PATH
unset -f _wsl_add_path
