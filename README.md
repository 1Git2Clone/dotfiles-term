# dotfiles-term

The terminal half of [nixos-dotfiles](https://git.hu-tao.dev/hutao/nixos-dotfiles):
zsh, tmux, neovim, git, the cli-utils scripts and the AI coding agents, on any
distro, plus a cut-down copy for servers that carries none of your identity.

Nothing here installs a program. Every command comes from the system's package
manager. Nix is only the build tool, and servers don't need it at all.

## Roles

A machine gets a list of roles. Each role is a module in `modules/` plus a
directory in `home/` that mirrors `$HOME`.

| Role | What it adds | Workstation | Server |
|---|---|:-:|:-:|
| `base` | zsh (vendored plugins, no framework), starship, `~/.profile.d`, tmux + popups/pins, neovim ([nvim-config](https://git.hu-tao.dev/hutao/nvim-config)), lazygit, `~/.gitconfig` with **no identity**, cli-utils' tmux/git/files/system scripts | ✓ | ✓ |
| `identity` | `~/.config/git/identity`: name, email, signing, credential helpers | ✓ | |
| `agents` | Claude Code, opencode, Codex, Cursor, Grok and Pi configs; one MCP catalog for all six (`mcp/`); the shared MCP servers as user services; ccstatusline; workmux; the agents' tmux and zsh role files | ✓ | |
| `secrets` | sops-nix with `~/.sops-nix/key.txt`: the LLM keys and the Forgejo push token | ✓ | |
| `kitty` | kitty's config, its colours rendered live from the palette (a `USR1` reloads open windows), and a quieter bell | ✓ | |

Without the identity role, git has no `user.email`, so a commit on a server
fails instead of going out under your name. If one server really needs an
identity (a deploy key, say), put it in `~/.config/git/local`. That file is
included last and dotfiles-term never manages it. The age key never leaves the
workstation.

## Workstation

```sh
nix run .#switch
```

This builds the home-manager generation and then:

1. Checks the requirements. A missing required command stops the switch; a
   missing optional one only prints a warning.
2. Lists any file home-manager would have to overwrite and asks once. Answer
   **y** and each file is moved to `<path>.pre-dotfiles-term`. Any other answer
   changes nothing.
3. Activates the generation, and tells you to `chsh` if your login shell isn't
   zsh.

## Servers

```sh
nix run .#push -- user@host [user@host...]
nix run .#push -- --uninstall user@host
```

`.#push` builds `serverTree` (only the `base` role) as plain files. The build
fails if any file mentions `/nix/store`. The tree is copied with `tar` over ssh
to `~/.local/share/dotfiles-term/incoming`, and its `install.sh` runs there.
`install.sh` does the same requirements and collision checks as `switch`, then
symlinks `~/...` to `~/.local/share/dotfiles-term/current/home/...`. The host
only needs ssh, tar and bash.

On each push, links that the new tree no longer has are removed, and the
previous tree stays in `previous/`. `--uninstall` removes every link and moves
the `.pre-dotfiles-term` backups back.

## Requirements

These come from the system, not this repo. Each role adds its own;
`nix eval .#homeConfigurations.server.config.term.requirementsText --raw`
lists them.

- **base, required:** zsh, tmux, git, nvim, fzf, zoxide, jq
- **base, optional:** starship, lsd, lazygit, atuin, rg, fastfetch, python3,
  tree-sitter and cc (nvim-treesitter's parsers), wl-copy
- **identity:** gpg (required), gh (optional)
- **agents:** node, npx, mcp-proxy, playwright-mcp and codebase-memory-mcp are
  required. The agent CLIs themselves, workmux and openrouter-image-mcp are
  optional.
- **kitty:** kitty, pkill (both optional)

Neovim's language servers and formatters come from mason, which works on any
FHS distro. Only NixOS needed them from Nix.

### Arch / CachyOS

The lists above are command names, so they hold on any distro. These are the
package names on Arch, and they're the only ones maintained. Elsewhere, `switch` (or a
server's install) names whatever is missing before it changes anything.

```sh
# base
sudo pacman -S zsh tmux git neovim fzf zoxide jq \
  starship lsd lazygit atuin ripgrep fastfetch python tree-sitter-cli gcc wl-clipboard
# identity
sudo pacman -S gnupg github-cli
# agents: node, and the shared MCP servers (not packaged)
sudo pacman -S nodejs npm uv
npm config set prefix ~/.npm-global      # npm -g without root; on the PATH already
npm i -g @playwright/mcp
uv tool install mcp-proxy
curl -L https://github.com/DeusData/codebase-memory-mcp/releases/latest/download/codebase-memory-mcp-linux-amd64.tar.gz \
  | tar -xz -C ~/.local/bin codebase-memory-mcp
# agents, optional
sudo pacman -S claude-code openai-codex
paru -S workmux-bin opencode-bin cursor-cli
# kitty
sudo pacman -S kitty
```

On plain Arch, `claude-code` comes from the AUR; CachyOS has it in its repos.

## Secrets

`secrets/secrets.yaml` holds only what the terminal needs (see
`secrets/secrets.example.yaml`). It is encrypted to the same two age
recipients as nixos-dotfiles (`.sops.yaml`). To create it from that repo's
file, re-encrypt a subset of it. Copying the `ENC[...]` blocks across doesn't
work: each value is encrypted with its own file's data key and key path, and
`sops.mac` covers the whole file.

```sh
nix develop -c bash -c '
  export SOPS_AGE_KEY_FILE=~/.sops-nix/key.txt
  sops decrypt ../nixos-dotfiles/secrets/secrets.yaml |
    yq "{\"llm\": .llm, \"git\": {\"forgejo_push_token\": .git.forgejo_push_token}}" |
    sops encrypt --filename-override secrets/secrets.yaml \
      --input-type yaml --output-type yaml /dev/stdin > secrets/secrets.yaml'
```

The plaintext only passes through the pipe and is never written to disk. On
activation, sops-nix's user service decrypts the secrets into
`$XDG_RUNTIME_DIR` and links `~/.config/sops-nix/secrets` to them. The modules
read the rendered paths from `config.sops.templates.*.path`. Until
`secrets/secrets.yaml` exists, the workstation home doesn't build (the server
tree doesn't need it).

## Vendored plugins

zsh-autosuggestions, zsh-syntax-highlighting, zsh-vi-mode, tmux-resurrect and
tmux-continuum are vendored in `vendor/`. Only their runtime files are kept,
pinned to the release tag in `vendor/sources.tsv`, with the resolved commits
recorded in `vendor/VENDOR.md`. Because they're plain files in the repo,
servers get them without fetching anything.

```sh
nix run .#vendor-update                         # re-fetch every pin
nix run .#vendor-update -- zsh/zsh-vi-mode v0.13.0   # move one pin
```

## Colours

There's one palette: `~/.config/term-colors/scheme.json`, in caelestia's
`scheme.json` format. It's an ordinary file that you own and edit in place,
the same way on every machine. `palette/scheme.json` in this repo only seeds
it on a machine that has none. A switch or push never overwrites it; to go
back to the default, delete it and switch or push again. Nothing has colours
built in.

When it exists, caelestia's live scheme
(`~/.local/state/caelestia/scheme.json`) takes priority over the palette.

**Read live** by:
- nvim (nvim-config's `utils/colors.lua`, which watches the file)
- the tmux popups (cli-utils' `caelestia-color.sh`)
- `~/.profile.d/colors.sh`, and through it the tmux statusline and borders
- the Claude notification hook

**Rendered** by `term-colors-apply` from `~/.config/term-colors/templates/`,
where `@key@` becomes `#<colours.key>`, into `~/.local/state/term-colors/`.
Each program is pointed at its rendered file:

| Template | Program | How it's pointed there |
|---|---|---|
| `starship.toml` | starship | `STARSHIP_CONFIG` |
| `lazygit.yml` | lazygit | `LG_CONFIG_FILE` |
| `ccstatusline.json` | ccstatusline | `~/.config/ccstatusline/settings.json` links to it |
| `workmux.yaml` | workmux | merged into its `config.yaml` by `hooks.d/workmux` |
| `kitty.conf` | kitty | `~/.config/kitty/colors.conf` links to it; `hooks.d/kitty` sends `USR1` |

After rendering, the scripts in `~/.config/term-colors/hooks.d/` run. `tmux`
repaints a running server.

It renders when the palette changes:
- **Workstation:** instantly, from the `term-colors.path` systemd user unit,
  which watches `%E/term-colors` and `%S/caelestia`.
- **Everywhere:** at the next zsh prompt. The check is two `stat`s in zsh, so
  an unchanged palette costs no fork.
- On every switch and push.

`term-colors-apply --force` renders by hand, and `--scheme` prints which
palette is in use.

## Layout

```text
flake.nix            homeConfigurations.{workstation,server}, serverTree, apps: switch/push/vendor-update
modules/             default.nix (term.* options -> home-manager), one module per role
home/<role>/         files placed in $HOME as they are
lib/                 files.nix, server-tree.nix
mcp/                 the MCP catalog and its renderer for the six agents
scripts/             install.sh (servers), switch.sh, push.sh, vendor-update.sh, check-encrypted.sh
tests/               end-to-end tests on fake homes, run by `nix flake check`
vendor/              third-party zsh/tmux plugins
palette/             scheme.json: the default palette, seeded once
data/  secrets/
```

## Checks

`nix flake check` builds the server tree (which fails on any `/nix/store`
reference), the workstation generation and both apps, then runs `tests/`.
The tests install the server tree into fake homes through every path:

- fresh install, a live palette edit and a re-push;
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

CI (`.github/workflows/ci.yml` on the GitHub mirror, with a twin in `.forgejo/workflows/`) runs the hooks and every check. It also
re-vendors from `vendor/sources.tsv` and fails on any difference.

## Inputs

`nvim-config` and `cli-utils` are read as source trees only, and nothing from
them is built. Both are locked to a revision, so a push to either needs
`nix flake update nvim-config cli-utils`.

## License

MIT, see [LICENSE](LICENSE). Third-party files keep their own licenses: the
plugins in `vendor/` (each with its upstream license file) and the opencode
agents and skills that ship a `LICENSE.txt`.
