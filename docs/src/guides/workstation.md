# Workstation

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

On a machine with a desktop, use
[dotfiles-desktop](https://1git2clone.github.io/dotfiles-desktop/)'s switch
instead. home-manager keeps one generation per user, so this repo's switch
would remove the desktop's links, and the desktop's would remove these. The
desktop builds one home holding both.

## What a switch leaves

- **Links** from `$HOME` into the generation, for every file under
  `home/<role>/` of each role the machine has.
- **Seeds**, copied once when absent and never touched again: the palette
  (`~/.config/term-colors/scheme.json`), the style
  (`~/.config/term-colors/style.json`) and lazy.nvim's lock files. Delete one
  and switch to get the default back.
- **Rendered files** in `~/.local/state/term-colors/`, made by
  `term-colors-apply` at the end of activation.
- **User services**: the palette watcher (`term-colors.path`), and with the
  agents role the shared MCP servers.
