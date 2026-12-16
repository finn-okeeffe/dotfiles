# .bashrc

# Source global definitions
if [ -f /etc/bashrc ]; then
    . /etc/bashrc
fi

# User specific environment
if ! [[ "$PATH" =~ "$HOME/.local/bin:$HOME/bin:" ]]; then
    PATH="$HOME/.local/bin:$HOME/bin:$PATH"
fi
export PATH

# Windows programs (winget, pwsh, pwsh.exe, cmd.exe ...), shared with ~/.zshenv
if [ -r ~/git/dotfiles/wsl/windows-path.sh ]; then
    . ~/git/dotfiles/wsl/windows-path.sh
fi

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

set -a
source ~/.env
set +a

export GALLIUM_DRIVER=d3d12
