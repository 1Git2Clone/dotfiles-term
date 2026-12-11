# Servers

```sh
nix run .#push -- user@host [user@host...]
nix run .#push -- --uninstall user@host
```

`.#push` builds `serverTree` (only the `base` role) as plain files. The build
fails if any file mentions `/nix/store`. The tree is copied with `tar` over ssh
to `~/.local/share/dotfiles-term/incoming`, and its `install.sh` runs there.

`install.sh` does the same requirements and collision checks as `switch`, then
symlinks `~/...` to `~/.local/share/dotfiles-term/current/home/...`. It copies
the seeds (palette, style, lazy.nvim's lock files) when absent, and renders the
templates once. The host only needs ssh, tar and bash.

On each push, links that the new tree no longer has are removed, and the
previous tree stays in `previous/`. `--uninstall` removes every link and moves
the `.pre-dotfiles-term` backups back.

## The look on a server

A server has its own `~/.config/term-colors/scheme.json` and `style.json`,
seeded from the repo on the first push and then the server's. Edit them there
the same way as on a workstation. With no systemd path unit, the re-render
happens at the next zsh prompt.
