# Ghostty, beside kitty: the same font and colours from style.json and the
# palette. Unlike kitty it honours fontAntialias, so a pixel font like
# Monocraft stays sharp at any size.
{
  config,
  lib,
  ...
}:
let
  files = import ../lib/files.nix { inherit lib; };
  state = "${config.home.homeDirectory}/.local/state/term-colors";
in
{
  config = lib.mkIf config.term.roles.ghostty {
    term.files = files.fromDir ../home/ghostty // {
      ".config/ghostty/style".source = config.lib.file.mkOutOfStoreSymlink "${state}/ghostty.conf";
      ".config/ghostty/smoothing".source =
        config.lib.file.mkOutOfStoreSymlink "${state}/ghostty-smoothing.conf";
    };

    term.requirements.optional = [
      "ghostty"
      # the live reload
      "pkill"
    ];
  };
}
