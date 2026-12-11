# `nix flake check` runs tests/install.sh in the sandbox: real zsh, tmux, git,
# jq, fzf and zoxide (the scripts and plugins need them to load); nvim is a
# stub, since nothing here starts it.
{
  pkgs,
  serverTree,
  generation,
}:
let
  tools = pkgs.symlinkJoin {
    name = "dotfiles-term-test-tools";
    paths = with pkgs; [
      zsh
      tmux
      git
      jq
      fzf
      zoxide
      (writeShellScriptBin "nvim" "exit 0")
    ];
  };
in
pkgs.runCommand "dotfiles-term-tests"
  {
    # script(1), for the tty prompts; getent, for the login-shell hint.
    nativeBuildInputs = [
      pkgs.util-linux
      pkgs.getent
    ];
    TREE = serverTree;
    GEN = generation;
    TOOLS = tools;
  }
  ''
    bash ${./install.sh} "$TMPDIR/t"
    touch $out
  ''
