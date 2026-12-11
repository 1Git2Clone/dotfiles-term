# Introduction

dotfiles-term is the terminal half of hutao's config: zsh, tmux, neovim, git,
the [cli-utils](https://git.hu-tao.dev/hutao/cli-utils) scripts and the AI
coding agents. It runs on any distro. It also builds a cut-down copy for
servers that carries none of your identity.

Nothing here installs a program. Every command comes from the system's package
manager. Nix is only the build tool, and servers don't need it at all.

[dotfiles-desktop](https://1git2clone.github.io/dotfiles-desktop/) sits on top
of it for a graphical desktop, and nixos-dotfiles will import both.

## Roles

A machine gets a list of roles. Each role is a module in `modules/` plus a
directory in `home/` that mirrors `$HOME`.

| Role | What it adds | Workstation | Server |
|---|---|:-:|:-:|
| `base` | zsh (vendored plugins, no framework), starship, `~/.profile.d`, tmux with its popups and pins, neovim ([nvim-config](https://git.hu-tao.dev/hutao/nvim-config)), lazygit, fastfetch, `~/.gitconfig` with **no identity**, cli-utils' tmux, git, files and system scripts, the live palette and style | ✓ | ✓ |
| `identity` | `~/.config/git/identity`: name, email, signing, credential helpers | ✓ | |
| `agents` | Claude Code, opencode, Codex, Cursor, Grok and Pi configs; one MCP catalog for all six (`mcp/`); the shared MCP servers as user services; ccstatusline; workmux; the agents' tmux and zsh role files | ✓ | |
| `secrets` | sops-nix with `~/.sops-nix/key.txt`: the LLM keys and the Forgejo push token | ✓ | |
| `kitty` | kitty's config, with its font and colours rendered live from the style and palette, a quieter bell, and fontconfig's defaults from the style | ✓ | |
| `ghostty` | Ghostty's config, with the same font and colours, and `fontAntialias` honoured, which kitty can't do | ✓ | |

Without the identity role, git has no `user.email`, so a commit on a server
fails instead of going out under your name. If one server really needs an
identity (a deploy key, say), put it in `~/.config/git/local`. That file is
included last and dotfiles-term never manages it. The age key never leaves the
workstation.

## Changing the look

Fonts and opacity are one line each in `~/.config/term-colors/style.json`, and
colours live in `~/.config/term-colors/scheme.json`. Both are plain files you
edit in place, and every program follows within a second on a workstation, or
at the next prompt on a server. See
[Fonts, opacity and colours](guides/style.md).
