# Requirements

These come from the system, not this repo. Each role adds its own. To print
them:

```sh
nix eval .#homeConfigurations.server.config.term.requirementsText --raw
```

- **base, required:** zsh, tmux, git, nvim, fzf, zoxide, jq
- **base, optional:** starship, lsd, lazygit, atuin, rg, fastfetch, python3,
  tree-sitter and cc (nvim-treesitter's parsers), wl-copy
- **identity:** gpg (required), gh (optional)
- **agents:** node, npx, mcp-proxy, playwright-mcp and codebase-memory-mcp are
  required. The agent CLIs themselves, workmux and openrouter-image-mcp are
  optional.
- **kitty:** kitty, pkill (both optional)
- **ghostty:** ghostty, pkill (both optional)

Neovim's language servers and formatters come from mason, which works on any
FHS distro. Only NixOS needed them from Nix.

The fonts that `style.json` names are the system's too: install them with the
package manager.

## Arch / CachyOS

The lists above are command names, so they hold on any distro. These are the
package names on Arch, and they're the only ones maintained. Elsewhere,
`switch` (or a server's install) names whatever is missing before it changes
anything.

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
# kitty, and the default font
sudo pacman -S kitty ttf-jetbrains-mono-nerd
# ghostty
sudo pacman -S ghostty
```

On plain Arch, `claude-code` comes from the AUR; CachyOS has it in its repos.
