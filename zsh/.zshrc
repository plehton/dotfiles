# Interactive shell config (after .zprofile)

# Initial settings                                                          {{{1
# ------------------------------------------------------------------------------
#

# per function profiling

# zmodload zsh/zprof
# zmodload zsh/datetime
# PS4='+$EPOCHREALTIME %N:%i> '
# exec 3>&2 2>/tmp/zshstart.out
# setopt xtrace prompt_subst

# OS detection
typeset -g _brew_prefix
[[ $OSTYPE == darwin* ]] && _brew_prefix=/opt/homebrew

# Set global variable(s)
fpath=($HOME/.zsh/functions/ $HOME/.zsh/completions/ \
  ${_brew_prefix:+"$_brew_prefix/completions/zsh/"} \
  ${_brew_prefix:+"$_brew_prefix/share/zsh/site-functions"} \
  $fpath)
typeset -U path fpath


# History
#
HISTFILE=~/.history
HISTSIZE=4000
SAVEHIST=$HISTSIZE
#}}}

# Options                                                                   {{{1
# ------------------------------------------------------------------------------
#
setopt EMACS                    # Command line editing in EMACS mode
setopt AUTOCD                   # Change dirs without cd and with ../...
setopt NO_CASE_GLOB             # Case insensitive globbing
setopt GLOB_COMPLETE            # Don't insert completion results to command line, use menu instead
setopt APPEND_HISTORY           # append history, do not owerwrite
setopt INC_APPEND_HISTORY       # adds commands as they are typed, not at shell exit
setopt EXTENDED_HISTORY         # add metadata to history
setopt SHARE_HISTORY            # share history between sessions
setopt HIST_IGNORE_DUPS         # do not store duplicates
setopt HIST_IGNORE_SPACE        # do not store commands starting with space
setopt HIST_FIND_NO_DUPS        # ignore duplicates when searching
setopt HIST_EXPIRE_DUPS_FIRST   # expire duplicates first
setopt HIST_REDUCE_BLANKS       # removes blank lines from history
setopt HIST_VERIFY              # Don't execute command substituted from history
setopt HIST_IGNORE_SPACE        # Don't save commands starting with space char
# }}}

# Funtions, aliases                                                         {{{1
# ------------------------------------------------------------------------------
#

source $HOME/.zsh/aliases
source $HOME/.zsh/exports # interactive shell only exports
[[ -r $HOME/.zsh/exports.local ]] && source $HOME/.zsh/exports.local
autoload -Uz $HOME/.zsh/functions/*(:t)
autoload -Uz add-zsh-hook
autoload -Uz vcs_info
# }}}

# Prompt                                                                    {{{1
#
. $HOME/.zsh/prompt

# Plugins                                                                   {{{1
#


# NOTE: must come before zsh-history-substring-search & zsh-syntax-highlighting.
autoload -U select-word-style
select-word-style bash # only alphanumeric chars are considered WORDCHARS
_hss_path="${_brew_prefix:+$_brew_prefix/share/zsh-history-substring-search/zsh-history-substring-search.zsh}"
_hss_path=${_hss_path:-/usr/share/zsh/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh}
[[ -t 0 && -t 1 && -f $_hss_path ]] && source $_hss_path


# Bindings                                                                  {{{1
#

if [[ -t 0 && -t 1 ]]; then
  if tput cbt &> /dev/null; then
    bindkey "$(tput cbt)" reverse-menu-complete # make Shift-tab go to previous completion
  fi

  bindkey '^[[A' history-substring-search-up
  bindkey '^[[B' history-substring-search-down
  bindkey '^P' history-substring-search-up
  bindkey '^N' history-substring-search-down

  autoload -U edit-command-line
  zle -N edit-command-line
  bindkey '^x^x' edit-command-line

  bindkey ' ' magic-space # do history expansion on space
fi


# Init completion system                                                    {{{1
# ------------------------------------------------------------------------------
#
autoload -Uz compinit
if [[ -n ~/.zcompdump(#qN.mh+24) ]]; then
  compinit
else
  compinit -C
fi

# `theme <TAB>` opens an interactive multi-column grid: type to narrow it,
# arrows to move, Enter to accept. `theme **<TAB>` opens fzf instead.
zmodload -i zsh/complist
zstyle ':completion:*:*:theme:*' menu select interactive
zstyle ':completion:*:*:theme:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'l:|=* r:|=*'
zstyle ':completion:*:*:theme:*' list-packed true


# Third party settings                                                      {{{1
# ------------------------------------------------------------------------------
#

# fzf
export FZF_DEFAULT_COMMAND='fd --type f --follow --hidden --exclude .git'
export FZF_CTRL_T_COMMAND=$FZF_DEFAULT_COMMAND
if [[ -t 0 && -t 1 ]] && command -v fzf >/dev/null 2>&1; then
  source <(fzf --zsh)
fi

# zoxide
if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init zsh --cmd cd)"
fi

# Warm up node.js in background (reduces cold start latency for pi, etc.)
(node -e '' &) 2>/dev/null

# worktrunk
if command -v wt >/dev/null 2>&1; then eval "$(command wt config shell init zsh)"; fi

# direnv
eval "$(direnv hook zsh)"

# profiling output
# zprof > /tmp/zshprof.out
# unsetopt xtrace
# exec 2>&3 3>&-

# vim: set ft=zsh foldmethod=marker:

