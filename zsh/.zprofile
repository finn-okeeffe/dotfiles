source $HOME/.env

typeset -g COPY_FILE_CONTENTS_DIR="${${(%):-%N}:A:h}"
export PATH="$COPY_FILE_CONTENTS_DIR:$PATH"

copy-file-contents() {
	command "$COPY_FILE_CONTENTS_DIR/copy-file-contents" "$@"
}

autoload edit-command-line; zle -N edit-command-line
bindkey -M vicmd v edit-command-line

alias icat='kitten icat'
alias codex='UV_CACHE_DIR=/tmp/codex-uv-cache codex'

# Asana CLI
export PATH="$HOME/go/bin:$PATH"
# Tab completion for asana is loaded in .zshrc, after compinit has run.

# Custom internal scripts
export PATH="$HOME/Projects/scarlatti-tools/bin:$PATH"
