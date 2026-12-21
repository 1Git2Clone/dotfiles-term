#!/bin/zsh
# zsh without a framework: the three vendored plugins, completion, history,
# and the tools that init themselves. Machine-specific parts come from the
# role files at the bottom, which only the roles a machine has install.

###############################################################################
# Environment: ~/.profile.d/*.sh (plain sh, one concern per file)
###############################################################################
for f in ~/.profile.d/*.sh(N); do
  source "$f"
done
unset f

(( $+commands[fastfetch] )) && fastfetch
[[ -f ~/.ghcup/env ]] && source ~/.ghcup/env

###############################################################################
# Options, history, completion (what oh-my-zsh's lib/ used to set)
###############################################################################
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=10000
setopt extended_history hist_expire_dups_first hist_ignore_dups \
  hist_ignore_space hist_verify share_history
setopt auto_cd auto_pushd pushd_ignore_dups pushdminus interactive_comments

zmodload zsh/complist
autoload -Uz compinit
mkdir -p ~/.cache/zsh
compinit -d ~/.cache/zsh/zcompdump-$ZSH_VERSION
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path ~/.cache/zsh

# $ needs an escape in zsh, while in bash it straight up doesn't parse.
\$() { "$@"; }

###############################################################################
# Plugins, vendored in ~/.local/share/zsh/plugins (dotfiles-term vendor/)
###############################################################################
_zsh_plugins=~/.local/share/zsh/plugins

# zsh-vi-mode rebinds keys when it initialises, so bindings for other widgets
# go in zvm_after_init (see atuin below) or they are overwritten.
source $_zsh_plugins/zsh-vi-mode/zsh-vi-mode.zsh
source $_zsh_plugins/zsh-autosuggestions/zsh-autosuggestions.zsh

###############################################################################
# Tools. zoxide is required; the rest are used when installed.
###############################################################################
# https://github.com/ajeetdsouza/zoxide
eval "$(zoxide init --cmd cd zsh)"

# https://github.com/starship/starship
(( $+commands[starship] )) && eval "$(starship init zsh)"

if (( $+commands[atuin] )); then
  eval "$(atuin init zsh)"
  function zvm_after_init() {
    bindkey -M viins '^R' atuin-search-viins
    bindkey -M viins '^S' atuin-search-viins
  }
fi

# https://github.com/bitwarden/clients (bw). bwu unlocks the vault for this
# terminal, so tools that read BW_SESSION don't ask again; the key is never
# stored, and bw lock invalidates it after an hour (for every terminal).
if (( $+commands[bw] )); then
  bwu() {
    export BW_SESSION="$(bw unlock --raw)" || return
    (sleep 3600; bw lock >/dev/null 2>&1) &!
  }
fi

###############################################################################
# Colours: re-render the templates when the palette changed since the last
# render (term-colors-apply). Checked in zsh, so an unchanged palette costs two
# stats per prompt and no fork. The workstation also renders instantly from a
# systemd path unit; this covers servers and anything that unit missed.
###############################################################################
autoload -Uz add-zsh-hook
_term_colors_check() {
  local state=${XDG_STATE_HOME:-$HOME/.local/state}
  local scheme=$state/caelestia/scheme.json
  [[ -r $scheme ]] || scheme=${XDG_CONFIG_HOME:-$HOME/.config}/term-colors/scheme.json
  [[ -e $state/term-colors/.rendered && ! $scheme -nt $state/term-colors/.rendered ]] && return
  term-colors-apply
}
add-zsh-hook precmd _term_colors_check

###############################################################################
# Per-role additions (~/.config/zsh/roles/*.zsh), e.g. the agents' hooks.
###############################################################################
for f in ~/.config/zsh/roles/*.zsh(N); do
  source "$f"
done
unset f

# Last, as its README asks: it wraps every widget defined before it.
source $_zsh_plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
unset _zsh_plugins
