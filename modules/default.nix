# The options every role writes into, and the one place they turn into
# home-manager config. Roles never set home.file themselves: term.files is
# what .#push copies to a server too, so a file set any other way would reach
# the workstation and silently not the servers.
{
  config,
  lib,
  inputs,
  ...
}:
let
  cfg = config.term;

  file = lib.types.submodule {
    options = {
      source = lib.mkOption {
        type = lib.types.path;
        description = "The file to link (or, on a server, copy).";
      };
      executable = lib.mkOption {
        type = lib.types.nullOr lib.types.bool;
        default = null;
        description = "Force the executable bit; null keeps the source's mode.";
      };
    };
  };
in
{
  imports = [
    inputs.sops-nix.homeManagerModules.sops
    ./base.nix
    ./identity.nix
    ./agents.nix
    ./secrets.nix
    ./kitty.nix
    ./ghostty.nix
  ];

  options.term = {
    roles = lib.genAttrs [ "base" "identity" "agents" "secrets" "kitty" "ghostty" ] (
      name:
      lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Whether this machine gets the ${name} role.";
      }
    );

    files = lib.mkOption {
      type = lib.types.attrsOf file;
      default = { };
      description = "Files to place, by path relative to $HOME.";
    };

    seeds = lib.mkOption {
      type = lib.types.attrsOf lib.types.path;
      default = { };
      description = ''
        Files written once, if absent, and then left to the program that
        rewrites them (lazy.nvim's lock file). Never linked.
      '';
    };

    requirements = {
      required = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Commands that must be on PATH; installing refuses without them.";
      };
      optional = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Commands that are used when present; installing only warns.";
      };
    };

    requirementsText = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      description = "requirements as `required <cmd>` / `optional <cmd>` lines.";
    };
  };

  config = {
    term.requirementsText = lib.concatLines (
      map (c: "required ${c}") (lib.unique cfg.requirements.required)
      ++ map (c: "optional ${c}") (
        lib.subtractLists cfg.requirements.required (lib.unique cfg.requirements.optional)
      )
    );

    home.stateVersion = "26.05";

    # No packages of its own: every program comes from the system, or from an
    # importer (nixos-dotfiles) whose home.packages override this default.
    home.packages = lib.mkDefault [ ];

    home.file = lib.mapAttrs (_: f: {
      inherit (f) source executable;
    }) cfg.files;

    home.activation.termSeeds = lib.hm.dag.entryAfter [ "writeBoundary" ] (
      lib.concatStrings (
        lib.mapAttrsToList (target: source: ''
          if [ ! -e "$HOME/${target}" ]; then
            run install -D -m644 ${source} "$HOME/${target}"
          fi
        '') cfg.seeds
      )
    );

    # home-manager's own manual pages, man-db, its mime database and news
    # would pull packages in.
    manual.manpages.enable = false;
    programs.man.enable = lib.mkDefault false;
    xdg.mime.enable = lib.mkDefault false;
    news.display = "silent";
  };
}
