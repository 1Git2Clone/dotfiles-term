#!/usr/bin/env bash
# The checks are eval'd strings, which shellcheck reads as unused or unexpanded.
# shellcheck disable=SC2016,SC2034,SC2120
# End-to-end tests in fake homes, run by `nix flake check` (tests/default.nix).
#
#   $1  scratch dir        TREE  the server tree (nix build .#serverTree)
#   GEN  the workstation's home-manager generation
#   TOOLS  a bin/ of the required commands, real except nvim
#
# Server: scripts/install.sh the way push.sh runs it, through every path it
# has (fresh, re-push, collision declined and accepted, a missing requirement,
# a dropped file, uninstall), then the shells it leaves behind. Workstation:
# the generation's home-files as linked, since a file copied to the store on
# its own -- away from its siblings -- only shows up there.
set -u
T=$1
fails=0
# ok NAME CHECK [CONTEXT]: CONTEXT, evaluated, is printed under a failure.
ok() {
  if eval "$2"; then echo "  PASS $1"; else
    echo "  FAIL $1"
    [[ -z ${3:-} ]] || eval "$3" 2>&1 | sed 's/^/    | /'
    fails=$((fails + 1))
  fi
}

mkdir -p "$T/stub" "$T/tmux"
cp -P "$TOOLS"/bin/* "$T/stub/"
export PATH=$T/stub:$PATH TMUX_TMPDIR=$T/tmux TERM=xterm-256color USER=${USER:-nobody}

# Starts an interactive zsh in $1 and prints one line: which plugins loaded,
# whether the agents role is there, and git's identity. Anything zsh writes
# to stderr while starting fails the caller.
zsh_probe() {
  HOME=$1 script -qec "zsh -ic 'print -r -- \"probe \${+functions[_zsh_highlight]} \${+functions[zvm_init]} \${+functions[_zsh_autosuggest_start]} \${+functions[claude]} [\$(git config user.email)]\"'" /dev/null 2>&1 | tr -d '\r'
}

# ── Server ──────────────────────────────────────────────────────────────────
echo "== server tree"
ok "nothing of the identity or agents roles" \
  '! grep -rlE "ivan@hu-tao.dev|OPENROUTER_API_KEY|sops-nix|EADC31C" "$TREE" && [[ ! -e $TREE/home/.claude && ! -e $TREE/home/.config/git/identity && ! -e $TREE/home/.config/kitty ]]'
ok "no store paths" '! grep -rlF /nix/store "$TREE"'

export HOME=$T/home
R=$HOME/.local/share/dotfiles-term
n=$(wc -l <"$TREE/manifest")
mkdir -p "$HOME" "$T/tree"
cp -r "$TREE/." "$T/tree/" && chmod -R u+w "$T/tree"
push() { # what push.sh does on the host, minus ssh
  rm -rf "$R/incoming" && mkdir -p "$R/incoming" && cp -r "$T/tree/." "$R/incoming/"
}
run() { bash "$R/incoming/install.sh" "$@" </dev/null; }
runy() { printf 'y\n' | script -qec "bash $R/incoming/install.sh" /dev/null; }
linkcount() { find "$HOME" -path "$R" -prune -o -type l -lname "$R/current/home/*" -print | wc -l; }

echo "1. fresh install"
push
out=$(run 2>&1)
ok "every manifest entry linked ($n)" '[[ $(linkcount) == "$n" ]]'
ok "seed copied, not linked" '[[ -f $HOME/.config/nvim/lazy-lock.json && ! -L $HOME/.config/nvim/lazy-lock.json ]]'
ok "palette seeded" '[[ -f $HOME/.config/term-colors/scheme.json && ! -L $HOME/.config/term-colors/scheme.json ]]'
ok "style seeded, its defaults linked" \
  '[[ -f $HOME/.config/term-colors/style.json && ! -L $HOME/.config/term-colors/style.json && -L $HOME/.config/term-colors/style.defaults.json ]]'
ok "incoming consumed" '[[ ! -e $R/incoming && -d $R/current ]]'
ok "colours rendered, no placeholder left" \
  '[[ -s $HOME/.local/state/term-colors/starship.toml ]] && ! grep -rqE "@[A-Za-z]+@" "$HOME/.local/state/term-colors"' \
  'printf "%s\n" "$out"; ls -la "$HOME/.local/state/term-colors"; grep -rnoE "@[A-Za-z]+@" "$HOME/.local/state/term-colors"'

echo "1b. the shells it leaves"
probe=$(zsh_probe "$HOME")
ok "zsh starts clean, all three plugins" '[[ $probe == "probe 1 1 1 0 []" ]]' 'printf "%s\n" "$probe"'
ok "tmux config loads, clipboard on" \
  '[[ $(tmux -L t -f "$HOME/.tmux.conf" new-session -d \; show -gv set-clipboard \; kill-server 2>&1) == on ]]'

echo "2. live palette"
sed -i 's/"primary": "[0-9a-fA-F]*"/"primary": "00ff00"/' "$HOME/.config/term-colors/scheme.json"
touch -d '+1 min' "$HOME/.config/term-colors/scheme.json"
bash "$HOME/.local/bin/term-colors-apply" >/dev/null 2>&1
ok "edit re-renders" 'grep -q "#00ff00" "$HOME/.local/state/term-colors/starship.toml"'

echo "2b. live style"
mkdir -p "$HOME/.config/term-colors/templates"
echo 'font @font@ @fontMono@' >"$HOME/.config/term-colors/templates/style-probe"
echo '{"font": "Probe Sans"}' >"$HOME/.config/term-colors/style.json"
touch -d '+2 min' "$HOME/.config/term-colors/style.json"
bash "$HOME/.local/bin/term-colors-apply" >/dev/null 2>&1
ok "style edit re-renders; unset keys fall back to the defaults" \
  '[[ $(cat "$HOME/.local/state/term-colors/style-probe") == "font Probe Sans "?* ]] && ! grep -q @ "$HOME/.local/state/term-colors/style-probe"' \
  'cat "$HOME/.local/state/term-colors/style-probe"'
rm "$HOME/.config/term-colors/templates/style-probe"

echo "3. re-push, nothing changed"
echo '{"mine":1}' >"$HOME/.config/nvim/lazy-lock.json"
push
out=$(run 2>&1)
ok "no prompt" '[[ $out != *"already exist"* ]]'
ok "seeds left alone" 'grep -q mine "$HOME/.config/nvim/lazy-lock.json" && grep -q 00ff00 "$HOME/.config/term-colors/scheme.json"'
ok "previous kept" '[[ -d $R/previous ]]'

echo "4. collision, declined (no tty)"
rm "$HOME/.zshrc"
echo "my own zshrc" >"$HOME/.zshrc"
snap() { (cd "$HOME" && find . -path ./.local/share/dotfiles-term -prune -o -print | sort | md5sum); }
before=$(snap)
push
out=$(run 2>&1)
ok "listed, nothing changed" '[[ $out == *"~/.zshrc"* && $out == *"othing was changed"* ]]'
ok "home untouched" '[[ $before == "$(snap)" && $(cat "$HOME/.zshrc") == "my own zshrc" ]]'
ok "incoming removed" '[[ ! -e $R/incoming ]]'

echo "5. collision, accepted"
push
out=$(runy 2>&1)
ok "backed up" '[[ $(cat "$HOME/.zshrc.pre-dotfiles-term") == "my own zshrc" ]]'
ok "linked" '[[ -L $HOME/.zshrc && $(linkcount) == "$n" ]]'

echo "6. required command missing"
mv "$T/stub/zoxide" "$T/zoxide.off"
push
out=$(run 2>&1)
rc=$?
ok "refused" '[[ $rc != 0 && $out == *"Required, not installed: zoxide"* ]]'
ok "optional only warned" '[[ $out == *"optional, not installed"* ]]'
ok "old install kept, incoming gone" '[[ $(linkcount) == "$n" && ! -e $R/incoming ]]'

echo "7. required command in ~/.local/bin only"
mv "$T/zoxide.off" "$HOME/.local/bin/zoxide.tmp"
mkdir -p "$HOME/.npm-global/bin" && mv "$HOME/.local/bin/zoxide.tmp" "$HOME/.npm-global/bin/zoxide"
push
out=$(run 2>&1)
ok "found on the PATH the new shells get" '[[ $out != *"Required, not installed"* && ! -e $R/incoming ]]'
mv "$HOME/.npm-global/bin/zoxide" "$T/stub/zoxide"

echo "8. file dropped from the tree"
drop=$(grep -m1 '^\.local/bin/' "$T/tree/manifest")
mv "$T/tree/home/$drop" "$T/dropped"
grep -vxF "$drop" "$T/tree/manifest" >"$T/m" && mv "$T/m" "$T/tree/manifest"
push
run >/dev/null 2>&1
ok "stale link ~/$drop removed" '[[ ! -e $HOME/$drop && ! -L $HOME/$drop && $(linkcount) == $((n - 1)) ]]'

echo "9. uninstall"
out=$(bash "$R/current/install.sh" --uninstall 2>&1)
ok "links gone" '[[ $(linkcount) == 0 && ! -e $R ]]'
ok "backup restored" '[[ ! -L $HOME/.zshrc && $(cat "$HOME/.zshrc") == "my own zshrc" ]]'
ok "seeds kept (yours now)" '[[ -f $HOME/.config/nvim/lazy-lock.json ]]'

# ── Workstation ─────────────────────────────────────────────────────────────
echo "== workstation generation"
W=$T/workstation
mkdir -p "$W"
cp -rP "$GEN/home-files/." "$W/"
chmod -R u+w "$W"
probe=$(zsh_probe "$W")
ok "zsh starts clean from store links, agents role on, identity set" \
  '[[ $probe == "probe 1 1 1 1 [ivan@hu-tao.dev]" ]]' 'printf "%s\n" "$probe"'
ok "kitty role: config and its colour template" \
  '[[ -e $W/.config/kitty/kitty.conf && -e $W/.config/term-colors/templates/kitty.conf && -e $W/.config/kitty/bell.conf ]]'
ok "ghostty role: config, its template and its hook" \
  '[[ -e $W/.config/ghostty/config && -e $W/.config/term-colors/templates/ghostty.conf && -x $W/.config/term-colors/hooks.d/ghostty ]]'
ok "no placeholder outside templates" \
  '! grep -rlE "@(primary|tertiary|crust|onPrimary|font|fontMono)@" -- $(find -L "$W" -type f -not -path "*/term-colors/templates/*" -not -path "*/nvim/*" -not -path "*/opencode/*")'

echo
if ((fails)); then
  echo "$fails failed"
  exit 1
fi
echo "all passed"
