# Known hazards

## Two switches, one generation

home-manager keeps one generation per user. Running this repo's `.#switch` on
a desktop activates a home without the desktop's roles, and every desktop link
disappears until dotfiles-desktop's switch runs again. On a desktop, only ever
use dotfiles-desktop's switch.

## Seeds don't update

`scheme.json`, `style.json` and the lazy.nvim lock files are copied once. A
change to the repo's defaults reaches a machine only where the file is still
missing. The style is protected against new keys by `style.defaults.json`,
which stays linked. A changed default value still needs the key deleted from
your file, or the file deleted.

## Font names are not checked

The renderer writes whatever name `style.json` holds. A name no installed font
has makes each program fall back to its own default, without an error. Check
the name with `fc-list : family`.

## The age key

`~/.sops-nix/key.txt` decrypts every secret. It is never pushed, never in the
server tree, and never read by anything but sops-nix.

## fontconfig takes XML

`fontconfig.conf` puts the font names into XML unescaped. A family name with
`&` or `<` in it breaks the file, and fontconfig ignores it with a warning.

## kitty always smooths

kitty ignores fontconfig's `antialias` ([kitty #367](https://github.com/kovidgoyal/kitty/issues/367):
the maintainer won't add it). A pixel font is only sharp there at a multiple
of its grid: Monocraft's is 9 px, so 6.75 or 13.5 pt on a 96 dpi screen. At
other sizes its small letters blur, a "c" into an "o". Ghostty's `monochrome`
flag, which `fontAntialias: false` sets, has no such limit.
