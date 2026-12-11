# Development

## Checks

`nix flake check` builds the server tree (which fails on any `/nix/store`
reference), the workstation generation and both apps, then runs `tests/`.
The tests install the server tree into fake homes through every path:

- fresh install, a live palette edit, a live style edit and a re-push;
- a collision declined, then one accepted;
- a missing requirement, and one found only in `~/.local/bin`;
- a file dropped from the tree, and uninstall.

After the install they start the shells it leaves. They also check the role
split: a server tree with nothing of your identity or the agents, and a
workstation with both.

The pre-commit hooks run nixfmt, statix, deadnix, shellcheck and `zsh -n`.
They also check that every value in `secrets/` is encrypted and that
`flake.lock` has no local inputs. To install them once per clone:

```sh
nix develop .#ci -c pre-commit install
```

## CI

Forgejo has no runner, so CI runs on the GitHub mirror:

- `.github/workflows/ci.yml` runs the hooks and every check. It also
  re-vendors from `vendor/sources.tsv` and fails on any difference.
  `.forgejo/workflows/ci.yml` is its twin, for when a runner comes back.
- `.github/workflows/pages.yml` builds this handbook with mdBook and publishes
  it to GitHub Pages, on every push to `docs/`.

To write the handbook with live reload:

```sh
nix develop -c mdbook serve docs
```

## Vendored plugins

zsh-autosuggestions, zsh-syntax-highlighting, zsh-vi-mode, tmux-resurrect and
tmux-continuum are vendored in `vendor/`. Only their runtime files are kept,
pinned to the release tag in `vendor/sources.tsv`, with the resolved commits
recorded in `vendor/VENDOR.md`. Because they're plain files in the repo,
servers get them without fetching anything.

```sh
nix run .#vendor-update                              # re-fetch every pin
nix run .#vendor-update -- zsh/zsh-vi-mode v0.13.0   # move one pin
```

## Inputs

`nvim-config` and `cli-utils` are read as source trees only, and nothing from
them is built. Both are locked to a revision, so a push to either needs
`nix flake update nvim-config cli-utils`. dotfiles-desktop locks this repo the
same way: after a push here, run `nix flake update dotfiles-term` there.
