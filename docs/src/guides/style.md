# Fonts, opacity and colours

Two plain files decide the look, on every machine:

| File | Holds | Seeded from |
|---|---|---|
| `~/.config/term-colors/style.json` | fonts and opacity | `palette/style.json` |
| `~/.config/term-colors/scheme.json` | colours, in caelestia's `scheme.json` format | `palette/scheme.json` |

Both are yours: a switch or push writes them only when they are missing, so
edit them in place. Every program that reads them follows within a second on a
workstation (the `term-colors.path` unit watches the folder), and at the next
zsh prompt everywhere else. To go back to the repo's default, delete the file
and switch or push again.

## Changing the font

One line:

```sh
jq '.font = "Monocraft" | .fontMono = "Monocraft"' ~/.config/term-colors/style.json > /tmp/style \
  && mv /tmp/style ~/.config/term-colors/style.json
```

Or open the file in an editor. The font has to be installed, and its name is
the family `fc-list : family` prints.

## The keys

| Key | Default | Used for |
|---|---|---|
| `font` | `JetBrainsMono Nerd Font` | interface text: bars, menus, notifications, the shell, GTK, Qt and KDE |
| `fontSize` | `10` | the interface's size, in points |
| `fontMono` | `JetBrainsMono Nerd Font` | terminals, code, and the `monospace` family |
| `fontMonoSize` | `9` | kitty's size, in points |
| `fontSymbols` | `JetBrainsMono Nerd Font Mono` | the Nerd Font icons in kitty and Ghostty (prompt, git, folders), whatever `fontMono` is |
| `fontSymbolsAdjust` | `0%` | the icons' height in Ghostty, as a change: `25%` is a quarter taller. Only new Ghostty windows pick a change up; kitty has no such setting |
| `fontAntialias` | `true` | smoothed glyph edges; `false` keeps a pixel font like Monocraft sharp, so its small letters stay readable. Ghostty and fontconfig's programs honour it; kitty always smooths |
| `windowOpacity` | `0.95` | Hyprland's focused windows |
| `windowOpacityInactive` | `0.85` | Hyprland's unfocused windows |
| `terminalOpacity` | `0.95` | Hyprland's focused terminals |
| `terminalOpacityInactive` | `0.9` | Hyprland's unfocused terminals |

This repo itself uses the fonts in kitty and in fontconfig's defaults (what
`sans-serif` and `monospace` mean, and `fontAntialias` for the two chosen
fonts), which reach every program that asks fontconfig. The opacity keys, and the font
everywhere else, are
[dotfiles-desktop](https://1git2clone.github.io/dotfiles-desktop/guides/style.html)'s.
A key you leave out of your file falls back to `style.defaults.json`, which a
switch keeps linked to the repo's `palette/style.json`. So a key added to the
repo later still works where your file is older.

## Colours

When it exists, caelestia's live scheme
(`~/.local/state/caelestia/scheme.json`) takes priority over
`scheme.json`. Nothing has colours built in.

**Read live** by:

- nvim (nvim-config's `utils/colors.lua`, which watches the file)
- the tmux popups (cli-utils' `caelestia-color.sh`)
- `~/.profile.d/colors.sh`, and through it the tmux statusline and borders
- the Claude notification hook

**Rendered** into a file each program is pointed at:

| Template | Program | How it's pointed there |
|---|---|---|
| `starship.toml` | starship | `STARSHIP_CONFIG` |
| `lazygit.yml` | lazygit | `LG_CONFIG_FILE` |
| `ccstatusline.json` | ccstatusline | `~/.config/ccstatusline/settings.json` links to it |
| `workmux.yaml` | workmux | merged into its `config.yaml` by `hooks.d/workmux` |
| `kitty.conf` | kitty (colours and font) | `~/.config/kitty/colors.conf` links to it; `hooks.d/kitty` sends `USR1` |
| `ghostty.conf` | Ghostty (colours and font) | `~/.config/ghostty/style` links to it; `hooks.d/ghostty` writes the smoothing flag and sends `USR2` |

`term-colors-apply --force` renders by hand, and `--scheme` prints which
palette is in use. [The renderer](../architecture/renderer.md) covers how.
