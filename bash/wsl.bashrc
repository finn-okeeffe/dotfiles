# .bashrc

# Source global definitions
if [ -f /etc/bashrc ]; then
    . /etc/bashrc
fi

# User specific environment
if ! [[ "$PATH" =~ "$HOME/.local/bin:$HOME/bin:" ]]; then
    PATH="$HOME/.local/bin:$HOME/bin:$PATH"
fi
PATH="/mnt/c/Program Files/PowerShell/7:$HOME/.local/bin:$PATH"
PATH="/mnt/c/Program Files/Obsidian/Obsidian:$PATH"
export PATH

# Uncomment the following line if you don't like systemctl's auto-paging feature:
# export SYSTEMD_PAGER=

# User specific aliases and functions
if [ -d ~/.bashrc.d ]; then
    for rc in ~/.bashrc.d/*; do
        if [ -f "$rc" ]; then
            . "$rc"
        fi
    done
fi
unset rc

# uv autocompletion
eval "$(uv generate-shell-completion bash)"
eval "$(uvx --generate-shell-completion bash)" 

# zoxide
eval "$(zoxide init bash --cmd cd)"

# yazi
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
		builtin cd -- "$cwd"
	fi
	rm -f -- "$tmp"
}

# environment variables
export EDITOR=nvim
export VISUAL=nvim
export JAVA_HOME="/usr/lib/jvm/java-21-openjdk"

# Bash vim mode
set -o vi

# Set up fzf key bindings and fuzzy completion
eval "$(fzf --bash)"

# Aliases
. ~/git/dotfiles/bash/aliases.sh

# Codex CLI Container
source ~/git/dockerfiles/codex-cli/bash/codexcli.sh

# Grep using markitdown
officegrep() {
    if [ "$#" -eq 0 ]; then
      printf 'Usage: officegrep [grep options] PATTERN\n' >&2
      return 2
    fi
    local file
    local status=1
    local grep_status
    while IFS= read -r -d '' file; do
      markitdown "$file" 2>/dev/null |
        grep -H --label="$file" "$@"
      grep_status=$?
      if [ "$grep_status" -eq 0 ]; then
        status=0
      elif [ "$grep_status" -gt 1 ]; then
        status=$grep_status
      fi
    done < <(
      find . -type f \( -iname '*.docx' -o -iname '*.pptx' -o -iname '*.xlsx' \) -print0
    )
    return "$status"
  }

set -a
source ~/.env
set +a

export GALLIUM_DRIVER=d3d12
