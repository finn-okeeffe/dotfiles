# ~/.zshenv is read by every zsh, including the non-interactive `zsh -c` and
# `zsh -lc` shells that Codex and Claude Code use to run commands. Keep it
# quick and free of output.

# Windows programs (pwsh.exe, explorer.exe, cmd.exe ...).
# WSL normally appends the Windows PATH, but programs started by systemd
# (such as t3code.service, which runs the agent threads) do not get it.
typeset -U path
path=(${path:#*/pwsh.exe})  # drop entries that point at the .exe, not its folder
for _winbin in \
  "/mnt/c/Program Files/PowerShell/7" \
  /mnt/c/Windows/System32 \
  /mnt/c/Windows/System32/WindowsPowerShell/v1.0 \
  /mnt/c/Windows
do
  [[ -d $_winbin ]] && path+=("$_winbin")
done
unset _winbin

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
