# ~/.zshenv is read by every zsh, including the non-interactive `zsh -c` and
# `zsh -lc` shells that Codex and Claude Code use to run commands. Keep it
# quick and free of output.

# Windows programs (winget, pwsh, pwsh.exe, explorer.exe, cmd.exe ...).
# WSL normally appends the Windows PATH, but programs started by systemd
# (such as t3code.service, which runs the agent threads) do not get it.
# The shared file is POSIX sh, so read it with sh options.
typeset -U path
path=(${path:#*/pwsh.exe})  # drop entries that point at the .exe, not its folder
[[ -r $HOME/git/dotfiles/wsl/windows-path.sh ]] &&
  emulate sh -c 'source "$HOME/git/dotfiles/wsl/windows-path.sh"'

# Commands run by coding agents. Agents write bash, so make `zsh -c` behave
# more like bash: unmatched globs stay literal instead of aborting with
# "no matches found", unquoted $vars split on spaces, and =~ fills
# BASH_REMATCH. Interactive shells and zsh scripts are unaffected.
if [[ -n $CLAUDECODE || -n $CODEX_CI || -n $CODEX_MANAGED_BY_NPM || -n $CODEX_THREAD_ID ]]; then
  export AGENT_SHELL=1
  if [[ -n $ZSH_EXECUTION_STRING && ! -o interactive ]]; then
    setopt no_nomatch sh_word_split bash_rematch
  fi
fi
