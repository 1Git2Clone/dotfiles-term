# The server role as a plain directory: no symlinks into a store and no store
# path inside any file, so it works on a machine without Nix. .#push copies it
# to ~/.local/share/dotfiles-term on the host and runs its install.sh.
#
#   home/<target>    every term.files entry, dereferenced, mode kept
#   seed/<target>    term.seeds: copied once, then the program owns them
#   manifest         the targets, one per line (install.sh's stale-link list)
#   requirements     `required <cmd>` / `optional <cmd>` lines
#   install.sh       links home/ into $HOME (see scripts/install.sh)
{
  lib,
  runCommandLocal,
  writeText,
  term,
}:
let
  copy =
    dir: files:
    lib.concatStringsSep "\n" (
      lib.mapAttrsToList (target: f: ''
        install -D -m ${
          if (f.executable or null) == true then "755" else "$(stat -L -c %a ${lib.escapeShellArg f.source})"
        } ${lib.escapeShellArg f.source} "$out/${dir}/"${lib.escapeShellArg target}
      '') files
    );

  manifest = writeText "manifest" (lib.concatLines (lib.attrNames term.files));
in
runCommandLocal "dotfiles-term-server" { } ''
  ${copy "home" term.files}
  ${copy "seed" (lib.mapAttrs (_: source: { inherit source; }) term.seeds)}
  chmod -R u+w,go-w "$out"
  cp ${manifest} "$out/manifest"
  cp ${writeText "requirements" term.requirementsText} "$out/requirements"
  install -m755 ${../scripts/install.sh} "$out/install.sh"

  # The whole point of this tree: it must not need a store on the host.
  if refs=$(grep -rlF /nix/store "$out"); then
    echo "server tree refers to /nix/store in:" >&2
    echo "$refs" | sed "s|^$out/|  |" >&2
    exit 1
  fi
''
