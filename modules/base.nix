# Everything a shell on any machine gets, the servers included: zsh, tmux,
# neovim, git without anyone's identity, the scripts, and the live colours.
# Nothing in here may name a store path inside a file -- the server tree check
# fails the build if one does -- so generated files are plain text and plugins
# are vendored.
#
# Colours are never baked in at build time: ~/.config/term-colors/scheme.json
# is the palette, an ordinary file you edit in place on any machine. nvim, the
# tmux popups and term-colors-apply read it live; the last renders the
# templates (starship, lazygit, ...) whenever it changes. palette/scheme.json
# here only seeds it on a machine that has none. ~/.config/term-colors/
# style.json is the same for fonts and opacity, over palette/style.json.
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  files = import ../lib/files.nix { inherit lib; };

  # lazy.nvim rewrites these, so they are seeds rather than links.
  nvimSrc = "${inputs.nvim-config}/nvim";
  nvimState = [
    "lazy-lock.json"
    "lazyvim.json"
  ];

  scripts = inputs.cli-utils.lib.scriptFiles;

  # The tmux scripts that only make sense with Claude Code or workmux running;
  # modules/agents.nix installs them.
  agentTmuxScripts = [
    "tmux-claude-tag-pane.sh"
    "tmux-resurrect-save-claude.sh"
    "tmux-resurrect-resume-claude.sh"
    "tmux-resurrect-drop-sidebars.sh"
    "tmux-layout-after-sidebar-remove.py"
  ];
in
{
  config = lib.mkIf config.term.roles.base {
    term.files =
      files.fromDir ../home/base
      // {
        # The defaults under style.json, linked so a key added later reaches
        # a style.json written before it.
        ".config/term-colors/style.defaults.json".source = ../palette/style.json;
      }
      // files.fromDir' ".local/share/zsh/plugins" ../vendor/zsh
      // files.fromDir' ".local/share/tmux/plugins" ../vendor/tmux
      // lib.filterAttrs (target: _: !(lib.elem (lib.removePrefix ".config/nvim/" target) nvimState)) (
        files.fromDir' ".config/nvim" nvimSrc
      )
      // files.bin (
        lib.removeAttrs scripts.tmux agentTmuxScripts
        // scripts.git
        // scripts.files
        // scripts.system
        // {
          # The popups' colours; falls back to term-colors/scheme.json.
          inherit (scripts.desktop) "caelestia-color.sh";
        }
      );

    term.seeds =
      lib.genAttrs (map (f: ".config/nvim/${f}") nvimState) (
        target: "${nvimSrc}/${lib.removePrefix ".config/nvim/" target}"
      )
      // {
        # Yours once written: a push or switch never touches it again. To go
        # back to the default, delete it and switch/push.
        ".config/term-colors/scheme.json" = ../palette/scheme.json;
        # Fonts and opacity, one key each: every app's font comes from here.
        ".config/term-colors/style.json" = ../palette/style.json;
      };

    # Render once the new templates are linked. Workstation only; install.sh
    # does the same on servers. The system's PATH, for its jq: activation runs
    # with home-manager's own. NixOS has no /usr/bin, so its profiles too.
    home.activation.termColors =
      lib.hm.dag.entryAfter
        [
          "linkGeneration"
          "termSeeds"
        ]
        ''
          run env PATH="$HOME/.local/bin:$HOME/.nix-profile/bin:/etc/profiles/per-user/$USER/bin:/run/current-system/sw/bin:/usr/local/bin:/usr/bin:/bin" \
            ${lib.getExe pkgs.bash} "$HOME/.local/bin/term-colors-apply" --force \
            || warnEcho "term-colors-apply failed; colours keep their last render"
        '';

    # Instant re-render on the workstation (servers re-render at the next
    # prompt): the palette and caelestia's live scheme, by directory -- editors
    # and caelestia replace the file, which a watch on the file itself loses.
    # %E and %S are $XDG_CONFIG_HOME and $XDG_STATE_HOME.
    systemd.user = {
      paths.term-colors = {
        Unit.Description = "Watch the terminal colour palette";
        Path = {
          PathChanged = [
            "%E/term-colors"
            "%S/caelestia"
          ];
          Unit = "term-colors.service";
        };
        Install.WantedBy = [ "default.target" ];
      };
      services.term-colors = {
        Unit.Description = "Render the terminal colours from the palette";
        Service = {
          Type = "oneshot";
          # jq, sed and tmux from the system; the scripts from ~/.local/bin.
          Environment = "PATH=%h/.local/bin:%h/.nix-profile/bin:/etc/profiles/per-user/%u/bin:/run/current-system/sw/bin:/usr/local/bin:/usr/bin:/bin";
          ExecStart = "%h/.local/bin/term-colors-apply";
        };
      };
    };

    term.requirements = {
      required = [
        "zsh"
        "tmux"
        "git"
        "nvim"
        "fzf"
        "zoxide"
        # colors.sh and every tmux popup read the scheme through it
        "jq"
      ];
      optional = [
        # nvim-treesitter compiles its parsers with these
        "tree-sitter"
        "cc"
        # the system clipboard on Wayland; elsewhere tmux and nvim use OSC 52
        "wl-copy"
        "starship"
        "lsd"
        "lazygit"
        "atuin"
        "rg"
        "fastfetch"
        "python3" # urlencode/urldecode, the .py scripts
      ];
    };
  };
}
