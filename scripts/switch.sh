# Activate the workstation home: `nix run .#switch`. Run by the flake's
# switch app, which sets GENERATION (the home-manager activation package) and
# REQUIREMENTS (`required <cmd>` / `optional <cmd>` lines).
#
# The same checks install.sh makes on a server, ahead of home-manager's own:
# a missing required command stops here, and so does a file in $HOME that
# home-manager would refuse to replace -- listed, and moved aside to
# <path>.pre-dotfiles-term only if you say yes. Anything else changes nothing.
suffix=.pre-dotfiles-term

warn() { printf '\033[33m%s\033[0m\n' "$*" >&2; }
die() {
  printf '\033[31m%s\033[0m\n' "$*" >&2
  exit 1
}

# Checked on the PATH the new shells will have, not this one's: a tool
# installed into ~/.local/bin or ~/.npm-global/bin is found only once
# ~/.profile.d/exports.sh is in place, which is what this switch installs.
# The generation's own home.packages count too: an importer (nixos-dotfiles)
# installs some requirements in the very generation this activates.
newpath=$(bash -c '. "$1" >/dev/null 2>&1; printf %s "$PATH"' _ "$GENERATION/home-files/.profile.d/exports.sh" || true)
PATH=$GENERATION/home-path/bin:${newpath:-$PATH}
missing=()
while read -r kind cmd; do
  [[ -n $cmd ]] || continue
  command -v "$cmd" >/dev/null 2>&1 && continue
  if [[ $kind == required ]]; then missing+=("$cmd"); else warn "optional, not installed: $cmd"; fi
done <"$REQUIREMENTS"
((${#missing[@]} == 0)) ||
  die "Required, not installed: ${missing[*]}. Install them (system packages, or a user install on the PATH ~/.profile.d sets up); nothing was changed."

# What home-manager links: every leaf of home-files. Ours already when it is a
# link into some generation's home-manager-files.
collisions=()
while IFS= read -r -d '' t; do
  dest=$HOME/$t
  [[ -e $dest || -L $dest ]] || continue
  [[ -L $dest && $(readlink "$dest") == /nix/store/*-home-manager-files/* ]] && continue
  collisions+=("$t")
done < <(cd "$GENERATION/home-files" && find . \( -type l -o -type f \) -printf '%P\0')

if ((${#collisions[@]})); then
  echo "These already exist and are not home-manager's:"
  printf '  ~/%s\n' "${collisions[@]}"
  answer=""
  if [[ -t 0 ]]; then
    read -r -p "Move them aside to <path>$suffix and switch? [y/N] " answer
  fi
  [[ $answer == [yY] ]] || {
    echo "Nothing was changed."
    exit 0
  }
  for t in "${collisions[@]}"; do
    dest=$HOME/$t$suffix
    [[ -e $dest || -L $dest ]] && dest=$dest.$(date +%s)
    mv "$HOME/$t" "$dest"
    echo "moved ~/$t -> ${dest#"$HOME"/}"
  done
fi

"$GENERATION/activate"

login=$(getent passwd "$USER" | cut -d: -f7)
if [[ ${login##*/} != zsh ]]; then
  echo
  echo "Your login shell is $login, not zsh. To switch:"
  echo "  chsh -s $(command -v zsh)"
fi
