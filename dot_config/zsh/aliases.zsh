# Aliases

# Interactive shells only. Harnesses that source this file into a
# non-interactive shell would hand model-run commands aliases with different
# flag semantics; pi's `shellCommandPrefix` did exactly that and cost 31 failed
# tool calls. Agents needing aliases should use a dedicated ~/.bash_aliases
# (pi docs/shell-aliases.md), not this file.
if [[ -n $ZSH_VERSION ]]; then
  [[ -o interactive ]] || return
else
  [[ $- == *i* ]] || return
fi

alias l="ls -lah"

alias vim="nvim"
alias mux="zellij"

# Never alias grep to rg. Their flags are incompatible: grep -E means
# "extended regex" but rg -E means --encoding, so `grep -E 'a|b'` dies with
# "unknown encoding: a|b". Agent shells inherit these aliases, which turned
# this into 31 failed tool calls across 12 pi sessions. Type `rg` when you
# want ripgrep; use plain `grep` for POSIX semantics.

