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
alias lab="cd $HOME/homelab/"
