---
name: dotfiles-first
description: Route config and setup tweaks to the dotfiles repos. Use this skill whenever the user asks to tweak configs, update skills, change editor/shell/tool setup, or adjust anything in ~/.config or ~/ dotfiles — even if they do not mention dotfiles explicitly. The live config paths are read-only nix-store symlinks; the dotfiles repos are the only writable source.
---

# Dotfiles-first

This machine's configs are placed by home-manager from three repos, all
under `~/projects/git.hu-tao.dev/hutao/`. The live paths (`~/.config/...`, etc.) are symlinks
into the nix store and are **read-only**. Never edit them in place and never
treat "read-only file system" as a dead end — it means you are editing the
wrong copy.

## Which repo

| Repo | Holds | Live file comes from |
| --- | --- | --- |
| `dotfiles-term` | shell, tmux, git, neovim, the terminals, agents and their skills | `home/<role>/<path>` → `~/<path>` |
| `dotfiles-desktop` | Hyprland, caelestia, desktop apps' config and themes | `home/<role>/<path>` → `~/<path>` |
| `nixos-dotfiles` | NixOS system config, and which packages get installed | no dotfiles at all |

Roles are the directories under `home/` (`base`, `agents`, `kitty`,
`ghostty`; `hyprland`, `apps`, `peripherals`). Example: live
`~/.config/opencode/skills/cli-first-repos/SKILL.md` is
`dotfiles-term/home/agents/.config/opencode/skills/cli-first-repos/SKILL.md`.
If a file alone does not take effect, check the repo's `modules/<role>.nix`.

A missing program is a package, not a config: it belongs in
`nixos-dotfiles/home/<role>.nix`.

## Rules

- After editing, do not commit, push, or switch unless asked. Report what
  changed and tell the user to switch when ready (`nix run .#switch`, no
  root) — switching is their step.

## Why

Editing the live symlink target fails with "read-only file system", and even
if a write succeeded it would be wiped on the next switch. The repos are
versioned, so changes there survive and apply to every session afterward.
This is also why "update a skill" means editing its source in dotfiles-term,
not the symlinked copy under `~/.config/opencode/skills/`.

## Examples

**Tweak a skill:** "update that cli skill to also cover GitLab" → edit
`~/projects/git.hu-tao.dev/hutao/dotfiles-term/home/agents/.config/opencode/skills/cli-first-repos/SKILL.md`,
then say "switch when ready". Don't write `~/.config/opencode/skills/...`
and stop at the read-only error.

**Change tool config:** "switch my terminal font" → edit under
`dotfiles-term/home/kitty/` or `home/ghostty/` (or the palette/font
settings the repo's README names), report, await the switch.

**New setup instruction:** "remember that I prefer X for all future
sessions" → if it is a repo-data habit, extend the relevant skill in
dotfiles-term; if it is machine setup, put it in the right repo. Never store
machine setup in a project's working tree.
