# Who you are: the half of git config that must never reach a server, and the
# terminal side of signing. ~/.gitconfig (base) includes the file this writes.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  secrets = config.term.roles.secrets;

  # Lookups only: after a push git asks the helper to store, and `store` on a
  # read-only sops file cannot. Empty first, so the cache above it does not
  # answer with a stale token.
  forgejo = lib.optionalString secrets ''
    [credential "https://git.hu-tao.dev"]
      helper =
      helper = "!f() { test \"$1\" = get && git credential-store --file=${
        config.sops.templates."git-credentials-hutao".path
      } get; }; f"
  '';
in
{
  config = lib.mkIf config.term.roles.identity {
    term.files.".config/git/identity".source = pkgs.writeText "git-identity" ''
      [user]
        name = Ivan
        email = ivan@hu-tao.dev
        signingkey = D7B6F6EB50C776B2A0ABFC2AE656E12B8EADC31C
      [commit]
        gpgSign = true
      [credential]
        helper = cache --timeout=3600
      [credential "https://github.com"]
        helper =
        helper = !gh auth git-credential
      [credential "https://gist.github.com"]
        helper =
        helper = !gh auth git-credential
      ${forgejo}'';

    term.requirements = {
      required = [ "gpg" ];
      optional = [ "gh" ];
    };
  };
}
