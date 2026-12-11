# The kitty terminal's config. A role of its own: a desktop has kitty, a
# server you ssh into never runs it.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  files = import ../lib/files.nix { inherit lib; };

  # kitty has no bell volume, only a sound file: the freedesktop bell at a
  # tenth of the amplitude (-20 dB).
  quietBell = pkgs.runCommand "bell-quiet.oga" { nativeBuildInputs = [ pkgs.sox ]; } ''
    sox ${pkgs.sound-theme-freedesktop}/share/sounds/freedesktop/stereo/bell.oga -t ogg $out vol 0.1
  '';
in
{
  config = lib.mkIf config.term.roles.kitty {
    term.files = files.fromDir ../home/kitty // {
      # The rendered colours, live: a palette change repaints kitty at once.
      ".config/kitty/colors.conf".source =
        config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.local/state/term-colors/kitty.conf";
      # What sans-serif and monospace mean, and the style's font smoothing:
      # for kitty, and every other program on this machine's desktop.
      ".config/fontconfig/conf.d/50-term-style.conf".source =
        config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.local/state/term-colors/fontconfig.conf";
      ".config/kitty/bell.conf".source = pkgs.writeText "bell.conf" ''
        bell_path ${quietBell}
      '';
    };

    term.requirements.optional = [
      "kitty"
      # the live reload
      "pkill"
    ];
  };
}
