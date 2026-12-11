# Helpers for term.files: every regular file under a directory, keyed by where
# it lands relative to $HOME.
{ lib }:
rec {
  # fromDir ./home/base         -> { ".zshrc" = { source = ...; }; ... }
  # fromDir' ".config/nvim" dir -> the same, under a prefix
  fromDir' =
    prefix: dir:
    lib.listToAttrs (
      map (
        file:
        let
          # A name, not a reference: an input's tree is a store path, and an
          # attribute name may not carry one.
          rel = builtins.unsafeDiscardStringContext (lib.removePrefix "${toString dir}/" (toString file));
        in
        {
          name = if prefix == "" then rel else "${prefix}/${rel}";
          # Inside the directory's one store copy, not the file alone: a path
          # value would be copied to the store by itself, and a script that
          # finds its siblings off its real location (zsh-syntax-highlighting's
          # ${0:A:h}) would find none.
          value.source = "${dir}/${rel}";
        }
      ) (lib.filesystem.listFilesRecursive dir)
    );

  fromDir = fromDir' "";

  # Executables on PATH: { "<name>" = path; } -> .local/bin/<name>.
  bin = lib.mapAttrs' (
    name: source:
    lib.nameValuePair ".local/bin/${name}" {
      inherit source;
      executable = true;
    }
  );
}
