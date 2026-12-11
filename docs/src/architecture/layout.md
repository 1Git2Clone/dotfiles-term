# Roles and layout

```text
flake.nix            homeConfigurations.{workstation,server}, serverTree, apps: switch/push/vendor-update, lib for dotfiles-desktop
modules/             default.nix (term.* options -> home-manager), one module per role
home/<role>/         files placed in $HOME as they are
lib/                 files.nix, server-tree.nix
mcp/                 the MCP catalog and its renderer for the six agents
scripts/             install.sh (servers), switch.sh, push.sh, vendor-update.sh, check-encrypted.sh
tests/               end-to-end tests on fake homes, run by `nix flake check`
vendor/              third-party zsh/tmux plugins
palette/             scheme.json and style.json: the defaults, seeded once
docs/                this handbook
data/  secrets/
```

## The term options

Roles never set `home.file` themselves. They write into a few options that
`modules/default.nix` turns into home-manager config, because `term.files` is
also what `.#push` copies to a server. A file set any other way would reach
the workstation and silently not the servers.

| Option | Meaning |
|---|---|
| `term.roles.<name>` | whether this machine has the role |
| `term.files` | files to link (on a server, copy), by path under `$HOME` |
| `term.seeds` | files written once when absent, then left to their program |
| `term.requirements.{required,optional}` | commands the switch checks for |

dotfiles-desktop reuses all of it: `lib.mkHome` takes extra modules that
declare their own `term.roles.<name>` and write the same options, so one
generation holds both repos' roles.

## Nothing from Nix at run time

No file in the base role may name a store path, since servers have no store.
The server tree's build fails if one does. Generated files are plain text, and
plugins are vendored rather than fetched.
