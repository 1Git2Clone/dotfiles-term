#!/usr/bin/env bash
# Install (or remove) the server tree on this machine. .#push copies the tree
# to ~/.local/share/dotfiles-term/incoming and runs this from there.
#
#   install.sh              check requirements and collisions, then link
#   install.sh --uninstall  remove the links and put any backups back
#
# Layout under ~/.local/share/dotfiles-term:
#   current/   the installed tree; every link in $HOME points into current/home
#   previous/  the one before it
#   incoming/  a pushed tree, until it is installed (or declined and removed)
#
# A path in $HOME that something else already owns is a collision. They are
# listed and you are asked once: yes moves each aside to
# <path>.pre-dotfiles-term and installs; anything else changes nothing at all.
set -euo pipefail

root="$HOME/.local/share/dotfiles-term"
suffix=.pre-dotfiles-term

say() { printf '%s\n' "$*"; }
warn() { printf '\033[33m%s\033[0m\n' "$*" >&2; }
die() {
  printf '\033[31m%s\033[0m\n' "$*" >&2
  exit 1
}

# Ours: a symlink to exactly where this tree would put it.
ours() { [[ -L $HOME/$1 && $(readlink "$HOME/$1") == "$root/current/home/$1" ]]; }

shell_hint() {
  local login
  login=$(getent passwd "$USER" 2>/dev/null | cut -d: -f7 || true)
  if [[ ${login##*/} != zsh ]]; then
    say ""
    say "Your login shell is ${login:-unknown}, not zsh. To switch:"
    say "  chsh -s $(command -v zsh || echo /path/to/zsh)"
  fi
}

do_uninstall() {
  [[ -f $root/current/manifest ]] || die "dotfiles-term is not installed here."
  local t restored=0 removed=0
  while IFS= read -r t; do
    if ours "$t"; then
      rm "$HOME/$t"
      removed=$((removed + 1))
      if [[ -e $HOME/$t$suffix || -L $HOME/$t$suffix ]]; then
        mv "$HOME/$t$suffix" "$HOME/$t"
        restored=$((restored + 1))
      fi
    fi
  done <"$root/current/manifest"
  rm -rf "$root"
  say "Removed $removed links, restored $restored backups."
}

do_install() {
  local here new
  here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
  [[ $here == "$root/incoming" ]] || die "Run from $root/incoming (that is what .#push does)."
  new=$here

  # Leave no trace on any way out short of a finished install. Globals: the
  # trap runs after this function has returned.
  installed=0
  trap '[[ $installed == 1 ]] || rm -rf "$root/incoming"' EXIT

  # ── Requirements ─────────────────────────────────────────────────────────
  # On the PATH the new shells will have (the incoming exports.sh), so a
  # user install in ~/.local/bin or ~/.npm-global/bin counts.
  local kind cmd missing=() newpath
  newpath=$(bash -c '. "$1" >/dev/null 2>&1; printf %s "$PATH"' _ "$new/home/.profile.d/exports.sh" || true)
  local PATH=${newpath:-$PATH}
  while read -r kind cmd; do
    [[ -n $cmd ]] || continue
    command -v "$cmd" >/dev/null 2>&1 && continue
    if [[ $kind == required ]]; then
      missing+=("$cmd")
    else
      warn "optional, not installed: $cmd"
    fi
  done <"$new/requirements"
  if ((${#missing[@]})); then
    die "Required, not installed: ${missing[*]}. Install them (system packages, or a user install on the PATH ~/.profile.d sets up); nothing was changed."
  fi

  # ── Collisions ───────────────────────────────────────────────────────────
  # A target that exists and is not our link, or a parent that is a file.
  local t p collisions=()
  while IFS= read -r t; do
    if [[ -e $HOME/$t || -L $HOME/$t ]]; then
      ours "$t" || collisions+=("$t")
    fi
    p=$(dirname "$t")
    while [[ $p != . ]]; do
      if [[ -e $HOME/$p && ! -d $HOME/$p ]]; then
        # shellcheck disable=SC2088 # ~ is for the reader, not expanded
        die "~/$p is a file, but ~/$t needs it to be a directory. Move it and push again; nothing was changed."
      fi
      p=$(dirname "$p")
    done
  done <"$new/manifest"

  if ((${#collisions[@]})); then
    say "These already exist and are not dotfiles-term's:"
    printf '  ~/%s\n' "${collisions[@]}"
    local answer=""
    if [[ -t 0 ]]; then
      read -r -p "Move them aside to <path>$suffix and install? [y/N] " answer
    else
      say "(no terminal to ask on)"
    fi
    [[ $answer == [yY] ]] || {
      say "Nothing was changed."
      exit 0
    }
  fi

  # ── Swap trees ───────────────────────────────────────────────────────────
  # Every link names current/home/..., so the swap is what updates them.
  rm -rf "$root/previous"
  [[ -d $root/current ]] && mv "$root/current" "$root/previous"
  mv "$new" "$root/current"
  installed=1

  for t in "${collisions[@]}"; do
    local dest=$HOME/$t$suffix
    [[ -e $dest || -L $dest ]] && dest=$dest.$(date +%s)
    mv "$HOME/$t" "$dest"
    say "moved ~/$t -> ${dest#"$HOME"/}"
  done

  # Links the previous tree had and this one does not.
  if [[ -f $root/previous/manifest ]]; then
    while IFS= read -r t; do
      ours "$t" && rm "$HOME/$t"
    done < <(comm -23 <(sort "$root/previous/manifest") <(sort "$root/current/manifest"))
  fi

  local n=0
  while IFS= read -r t; do
    mkdir -p "$(dirname "$HOME/$t")"
    ours "$t" || ln -sfn "$root/current/home/$t" "$HOME/$t"
    n=$((n + 1))
  done <"$root/current/manifest"

  # Seeds: written once, then the program's own.
  if [[ -d $root/current/seed ]]; then
    while IFS= read -r -d '' t; do
      t=${t#"$root/current/seed/"}
      [[ -e $HOME/$t ]] || install -D -m644 "$root/current/seed/$t" "$HOME/$t"
    done < <(find "$root/current/seed" -type f -print0)
  fi

  # The colours, from the palette just installed (the next prompt would too).
  if [[ -x $HOME/.local/bin/term-colors-apply ]]; then
    bash "$HOME/.local/bin/term-colors-apply" --force || warn "term-colors-apply failed; run it again once fixed."
  fi

  say "Installed: $n files linked from $root/current."
  shell_hint
}

case "${1:-}" in
  --uninstall) do_uninstall ;;
  "") do_install ;;
  *) die "usage: install.sh [--uninstall]" ;;
esac
