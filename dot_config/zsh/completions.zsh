# -----------------
# Completion system
# -----------------
# Replaces zim's `completion` module. That module globbed and stat'ed every
# fpath entry on every shell start (~13ms) just to decide whether the dump was
# stale. Loading the compiled dump costs ~5ms, so instead we rebuild it when it
# is missing or more than a week old.
#
# Source this before zim's init.zsh: several modules (fzf-tab) require an
# initialised completion system, and $ZIM_HOME must already be set so that
# zsh-completions' fpath entry ends up in the dump.

typeset -U fpath
# Module function dirs plus zsh-completions, so their completion functions are
# part of the dump (zim's init.zsh adds them later, which is too late now).
fpath=(
  ${ZIM_HOME}/modules/*/functions(N/)
  ${ZIM_HOME}/modules/zsh-completions/src
  $fpath
)

() {
  local zdumpfile="${ZDOTDIR:-${HOME}}/.zcompdump"
  local -i stale=0

  if [[ ! -s ${zdumpfile} ]]; then
    stale=1
  elif zmodload -F zsh/stat b:zstat 2>/dev/null &&
       zmodload -F zsh/datetime b:EPOCHSECONDS 2>/dev/null; then
    local -A st
    if zstat -H st +mtime -- ${zdumpfile} 2>/dev/null; then
      (( EPOCHSECONDS - st[mtime] > 7 * 24 * 3600 )) && stale=1
    fi
  fi

  autoload -Uz compinit
  if (( stale )); then
    compinit -d ${zdumpfile} || return 1
    zcompile ${zdumpfile} 2>/dev/null
  else
    # -C skips the security check; the dump was written by us.
    compinit -C -d ${zdumpfile}
  fi
}

# Rebuild the dump on demand, e.g. after installing a new tool:
#   compdump-rebuild
compdump-rebuild() {
  local zdumpfile="${ZDOTDIR:-${HOME}}/.zcompdump"
  rm -f ${zdumpfile}{,.dat,.zwc}
  autoload -Uz compinit && compinit -d ${zdumpfile} && zcompile ${zdumpfile}
}

#
# Zsh options
#
# Move cursor to end of word if a full completion is inserted.
setopt ALWAYS_TO_END
# Completion is done from both ends of the cursor.
setopt COMPLETE_IN_WORD
# Don't beep on ambiguous completions.
setopt NO_LIST_BEEP
# Case insensitive globbing (matches zim's default case-sensitivity).
setopt NO_CASE_GLOB

#
# Styles
#
# Enable caching
zstyle ':completion::complete:*' use-cache on

# Group matches and describe.
zstyle ':completion:*' menu select
zstyle ':completion:*:matches' group yes
zstyle ':completion:*:options' description yes
zstyle ':completion:*:options' auto-description '%d'
zstyle ':completion:*:corrections' format '%F{green}-- %d (errors: %e) --%f'
zstyle ':completion:*:descriptions' format '%F{yellow}-- %d --%f'
zstyle ':completion:*:messages' format '%F{purple}-- %d --%f'
zstyle ':completion:*:warnings' format '%F{red}-- no matches found --%f'
zstyle ':completion:*' group-name ''
zstyle ':completion:*' verbose yes
# "Smart" case sensitivity. Case insensitive is
# 'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' which is broken in Zsh 5.9.
# See https://www.zsh.org/mla/workers/2022/msg01229.html
zstyle ':completion:*' matcher-list 'm:{[:lower:]}={[:upper:]}' '+r:|[._-]=* r:|=*' '+l:|=*'

# Insert a TAB character instead of performing completion when left buffer is empty.
zstyle ':completion:*' insert-tab false

# Ignore useless commands and functions
zstyle ':completion:*:functions' ignored-patterns '(_*|pre(cmd|exec)|prompt_*)'
# Array completion element sorting.
zstyle ':completion:*:*:-subscript-:*' tag-order 'indexes' 'parameters'

# Directories
if (( ${+LS_COLORS} )); then
  zstyle ':completion:*:default' list-colors ${(s.:.)LS_COLORS}
else
  # Use same LS_COLORS definition from zim's utility module.
  zstyle ':completion:*:default' list-colors ${(s.:.):-di=1;34:ln=35:so=32:pi=33:ex=31:bd=1;36:cd=1;33:su=30;41:sg=30;46:tw=30;42:ow=30;43}
fi
zstyle ':completion:*:*:cd:*:directory-stack' menu yes select
zstyle ':completion:*' squeeze-slashes true

# History
zstyle ':completion:*:history-words' stop yes
zstyle ':completion:*:history-words' remove-all-dups yes
zstyle ':completion:*:history-words' list false
zstyle ':completion:*:history-words' menu yes

# Populate hostname completion. Evaluated lazily, at completion time.
zstyle -e ':completion:*:hosts' hosts 'reply=(
  ${=${=${=${${(f)"$(cat {/etc/ssh/ssh_,~/.ssh/}known_hosts{,2} 2>/dev/null)"}%%[#| ]*}//\]:[0-9]*/ }//,/ }//\[/ }
  ${=${(f)"$(cat /etc/hosts 2>/dev/null; (( ${+commands[ypcat]} )) && ypcat hosts 2>/dev/null)"}%%(\#)*}
  ${=${${${${(@M)${(f)"$(cat ~/.ssh/config{,.d/*(N)} 2>/dev/null)"}:#Host *}#Host }:#*\**}:#*\?*}}
)'

# Don't complete uninteresting users...
zstyle ':completion:*:*:*:users' ignored-patterns \
  '_*' adm amanda apache avahi beaglidx bin cacti canna clamav daemon dbus \
  distcache dovecot fax ftp games gdm gkrellmd gopher hacluster haldaemon \
  halt hsqldb ident junkbust ldap lp mail mailman mailnull mldonkey mysql \
  nagios named netdump news nfsnobody nobody nscd ntp nut nx openvpn \
  operator pcap postfix postgres privoxy pulse pvm quagga radvd rpc rpcuser \
  rpm shutdown squid sshd sync uucp vcsa xfs

# ... unless we really want to.
zstyle ':completion:*' single-ignored show

# Ignore multiple entries.
zstyle ':completion:*:(rm|kill|diff):*' ignore-line other
zstyle ':completion:*:rm:*' file-patterns '*:all-files'

# Man
zstyle ':completion:*:manuals' separate-sections true
zstyle ':completion:*:manuals.(^1*)' insert-sections true