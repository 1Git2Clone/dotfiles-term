# dotfiles-term

[![CI Icon]][CI Status]&emsp;[![Pages Icon]][Pages Status]&emsp;[![Handbook Icon]][Handbook]&emsp;[![License Icon]][License]&emsp;[![Nix Icon]][Nix]

[CI Icon]: https://github.com/1Git2Clone/dotfiles-term/actions/workflows/ci.yml/badge.svg
[CI Status]: https://github.com/1Git2Clone/dotfiles-term/actions/workflows/ci.yml
[Pages Icon]: https://github.com/1Git2Clone/dotfiles-term/actions/workflows/pages.yml/badge.svg
[Pages Status]: https://github.com/1Git2Clone/dotfiles-term/actions/workflows/pages.yml
[Handbook Icon]: https://img.shields.io/badge/docs-handbook-eb6c6c
[Handbook]: https://1git2clone.github.io/dotfiles-term/
[License Icon]: https://img.shields.io/badge/license-MIT-blue.svg
[License]: LICENSE
[Nix Icon]: https://img.shields.io/badge/nix-flake-5277c3.svg?logo=nixos&logoColor=white
[Nix]: flake.nix

The terminal half of hutao's config: zsh, tmux, neovim, git, the cli-utils
scripts and the AI coding agents, on any distro, plus a cut-down copy for
servers that carries none of your identity.

Nothing here installs a program. Every command comes from the system's package
manager. Nix is only the build tool, and servers don't need it at all.
[dotfiles-desktop](https://git.hu-tao.dev/hutao/dotfiles-desktop) sits on top
of it for a graphical desktop.

**The [handbook](https://1git2clone.github.io/dotfiles-term/) has the full
documentation.**

## Roles

| Role | What it adds | Workstation | Server |
|---|---|:-:|:-:|
| `base` | zsh, starship, tmux, neovim, lazygit, fastfetch, git with **no identity**, the cli-utils scripts, the live palette and style | ✓ | ✓ |
| `identity` | git's name, email, signing and credential helpers | ✓ | |
| `agents` | Claude Code, opencode, Codex, Cursor, Grok and Pi, one MCP catalog for all six, workmux | ✓ | |
| `secrets` | sops-nix: the LLM keys and the Forgejo push token | ✓ | |
| `kitty` | kitty, its font and colours rendered live, a quieter bell | ✓ | |
| `ghostty` | Ghostty, the same, and sharp pixel fonts with `fontAntialias: false` | ✓ | |

## Use

```sh
nix run .#switch                        # this machine (on a desktop: dotfiles-desktop's switch)
nix run .#push -- user@host             # a server, over ssh; it needs no nix
nix run .#push -- --uninstall user@host
```

Both check the requirements first and ask once before replacing any file. See
[Workstation](https://1git2clone.github.io/dotfiles-term/guides/workstation.html),
[Servers](https://1git2clone.github.io/dotfiles-term/guides/servers.html) and
[Requirements](https://1git2clone.github.io/dotfiles-term/guides/requirements.html).

## The look

Fonts and opacity are one line each in `~/.config/term-colors/style.json`, and
the colours are `~/.config/term-colors/scheme.json` (or caelestia's live
scheme). Both are plain files you edit in place. Everything follows within a
second, with no switch:

```json
{ "font": "Monocraft", "fontMono": "Monocraft", "fontSize": 10, "fontMonoSize": 9 }
```

See [Fonts, opacity and colours](https://1git2clone.github.io/dotfiles-term/guides/style.html).

## Checks

```sh
nix flake check                          # builds, end-to-end install tests on fake homes
nix develop .#ci -c pre-commit install   # the same hooks as CI, once per clone
nix develop -c mdbook serve docs         # the handbook, live
```

## License

MIT, see [LICENSE](LICENSE). Third-party files keep their own licenses: the
plugins in `vendor/` (each with its upstream license file) and the opencode
agents and skills that ship a `LICENSE.txt`.
