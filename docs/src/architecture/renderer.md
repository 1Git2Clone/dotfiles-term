# The renderer

`~/.local/bin/term-colors-apply` turns templates into config files. Everything
that follows the palette or the style without reading it live goes through it.

```text
~/.config/term-colors/templates/<name>   a template, linked by whichever role owns it
~/.local/state/term-colors/<name>        the rendered file the program is pointed at
~/.local/state/term-colors/style.json    the style in effect, defaults merged in
~/.config/term-colors/hooks.d/*          run afterwards, with the palette and style paths
```

## Placeholders

| Form | Renders as | Example use |
|---|---|---|
| `@key@` (a colour) | `#rrggbb` | most configs |
| `@key.hex@` | `rrggbb` | an appended alpha: `@key.hex@ee` |
| `@key.rgb@` | `r,g,b` | CSS `rgba(@key.rgb@, 0.5)` |
| `@key@` (a style key) | its value, as text | `font_family @fontMono@` |

A placeholder left over after rendering, which means a typo or a missing key,
is reported on stderr with the template's name. dotfiles-desktop's checks fail
on one.

## The style merge

The style is `style.defaults.json` (linked from the repo) with
`style.json` (yours) merged over it, key by key. The result is written to
`~/.local/state/term-colors/style.json`, which hooks read. Values are free
text: the renderer escapes `\`, `/` and `&` for `sed`. A template still has to
quote a value where its own format needs it, as in CSS's
`font-family: "@font@"`.

## When it runs

- **Workstation:** instantly, from the `term-colors.path` systemd user unit,
  which watches `%E/term-colors` (the palette, the style, the templates) and
  `%S/caelestia` (caelestia's live scheme).
- **Everywhere:** at the next zsh prompt. The check is two `stat`s in zsh, so
  an unchanged palette costs no fork.
- On every switch and push, forced.

It renders only when the palette, the style, a template or a hook is newer
than its last render.

## Hooks

Each executable in `hooks.d/` runs after a render, with the palette's path and
the merged style's path as its arguments. A hook is for whatever must be told
(kitty's `USR1`, tmux's repaint) or merged into a file another program also
writes (workmux's `config.yaml`; on the desktop, `kdeglobals`, GTK's settings
and caelestia's `shell.json`). A failing hook is reported and the others still
run.
