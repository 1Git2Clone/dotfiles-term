{
  description = "hutao's terminal environment: shell, tmux, neovim, scripts and the AI agents";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Read as source trees only: nothing from either is built. The nvim tree
    # is linked as it is (it installs with plain stow on any distro), and
    # cli-utils' lib.scriptFiles names its scripts as plain files.
    #
    # Locked to a revision: a push to either needs `nix flake update <name>`.
    nvim-config.url = "git+https://git.hu-tao.dev/hutao/nvim-config?ref=main";
    cli-utils = {
      url = "git+https://git.hu-tao.dev/hutao/cli-utils?ref=main";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      nixpkgs,
      home-manager,
      ...
    }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      inherit (nixpkgs) lib;

      # One home per machine kind. A role is a directory under home/ plus a
      # module under modules/; a machine is the roles it turns on.
      mkHome =
        {
          username,
          homeDirectory,
          roles,
          # Another flake's roles (dotfiles-desktop): modules that declare
          # term.roles.<name> and write term.files like the ones here.
          modules ? [ ],
          # An importer's own nixpkgs (nixos-dotfiles: the system's, unfree
          # allowed), so its home.packages and the system share one store.
          pkgs ? nixpkgs.legacyPackages.${system},
        }:
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = { inherit inputs; };
          modules = [
            ./modules
            {
              home = { inherit username homeDirectory; };
              term.roles = lib.genAttrs roles (_: true);
            }
          ]
          ++ modules;
        };

      # `nix run .#switch` for any home: requirements, collisions, activate.
      mkSwitch =
        name: home:
        pkgs.writeShellApplication {
          inherit name;
          runtimeEnv = {
            GENERATION = home.activationPackage;
            REQUIREMENTS = pkgs.writeText "requirements" home.config.term.requirementsText;
          };
          text = builtins.readFile ./scripts/switch.sh;
        };

      homes = {
        # Your own machine: everything, including who you are and your keys.
        workstation = mkHome {
          username = "hutao";
          homeDirectory = "/home/hutao";
          roles = [
            "base"
            "identity"
            "agents"
            "secrets"
            "kitty"
            "ghostty"
          ];
        };

        # Anything you ssh into. Only `base`: no identity, no agents, no
        # secrets. It is never activated by home-manager; .#push copies
        # serverTree, which is store-free, to the host. The username and home
        # are placeholders, since nothing in the base role writes either
        # down -- the `no-store-refs` check would not catch that, so keep it so.
        server = mkHome {
          username = "server";
          homeDirectory = "/home/server";
          roles = [ "base" ];
        };
      };

      # Also under checks, so `nix flake check` builds (and shellchecks) both.
      lintTools = with pkgs; [
        pre-commit
        nixfmt
        statix
        deadnix
        shellcheck
        zsh
      ];

      switchApp = mkSwitch "dotfiles-term-switch" homes.workstation;

      pushApp = pkgs.writeShellApplication {
        name = "dotfiles-term-push";
        runtimeEnv.TREE = serverTree;
        text = builtins.readFile ./scripts/push.sh;
      };

      serverTree = pkgs.callPackage ./lib/server-tree.nix {
        inherit (homes.server.config) term;
      };
    in
    {
      homeConfigurations = homes;

      # For dotfiles-desktop, which builds one home of these roles and its own:
      # home-manager keeps one generation per user, so two switches would
      # each delete the other's links.
      lib = {
        inherit mkHome mkSwitch;
        files = import ./lib/files.nix { inherit lib; };
      };

      packages.${system} = {
        inherit serverTree;
        workstation = homes.workstation.activationPackage;
        default = serverTree;
      };

      apps.${system} = {
        # nix run .#switch -- activate the workstation home, after the
        # requirement and collision checks (scripts/switch.sh).
        switch = {
          type = "app";
          program = lib.getExe switchApp;
        };

        # nix run .#push -- user@host...   (or --uninstall user@host...)
        push = {
          type = "app";
          program = lib.getExe pushApp;
        };

        vendor-update = {
          type = "app";
          program = lib.getExe (
            pkgs.writeShellApplication {
              name = "vendor-update";
              runtimeInputs = [
                pkgs.git
                pkgs.gawk
              ];
              text = ''exec ${./scripts/vendor-update.sh} "$@"'';
            }
          );
        };
      };

      checks.${system} = {
        inherit serverTree switchApp pushApp;
        # Every install path on a fake home, plus the shells it leaves.
        tests = import ./tests {
          inherit pkgs serverTree;
          generation = homes.workstation.activationPackage;
        };
        workstation = homes.workstation.activationPackage;
      };

      devShells.${system} = {
        default = pkgs.mkShell {
          packages = lintTools ++ [
            pkgs.mdbook
            pkgs.sops
            pkgs.age
            pkgs.yq-go
            pkgs.shfmt
          ];
        };
        # What CI and the pre-commit hooks run in; mdbook builds docs/.
        ci = pkgs.mkShell { packages = lintTools ++ [ pkgs.mdbook ]; };
      };

      formatter.${system} = pkgs.nixfmt;
    };
}
