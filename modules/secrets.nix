# sops-nix, home-manager flavour: secrets/secrets.yaml decrypted with the age
# key at ~/.sops-nix/key.txt into files only you can read, under
# $XDG_RUNTIME_DIR. Only the workstation has this role; a server never holds
# the key, so nothing on one can render or name a secret.
#
# Other modules read the rendered paths off config.sops.templates.*.path, and
# only when this role is on.
{ config, lib, ... }:
let
  # The key under `llm:` in secrets.yaml, by the env var every SDK and agent
  # already reads. A key listed here but absent from secrets.yaml fails
  # activation, so add the two together.
  llmKeys = {
    openrouter = "OPENROUTER_API_KEY";
    opencode = "OPENCODE_API_KEY";
    vercel = "AI_GATEWAY_API_KEY";
    minimax = "MINIMAX_API_KEY";
  };
in
{
  options.term.llmKeys = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = llmKeys;
    readOnly = true;
    description = "secrets.yaml llm/<key> by the environment variable it is exported as.";
  };

  config = lib.mkIf config.term.roles.secrets {
    sops = {
      defaultSopsFile = ../secrets/secrets.yaml;
      defaultSopsFormat = "yaml";
      age.keyFile = "${config.home.homeDirectory}/.sops-nix/key.txt";
      age.sshKeyPaths = [ ];

      secrets = {
        # Read only by the git-credentials-hutao template.
        "git/forgejo_push_token" = { };
      }
      // lib.mapAttrs' (name: _: lib.nameValuePair "llm/${name}" { }) llmKeys;

      # VAR=value per provider, for ~/.profile.d/llm-env.sh and the MCP units.
      templates."llm.env".content = lib.concatStringsSep "\n" (
        lib.mapAttrsToList (name: var: "${var}=${config.sops.placeholder."llm/${name}"}") llmKeys
      );

      # git's credential-store format, read by ~/.config/git/identity's helper
      # for git.hu-tao.dev. A PAT with write scope.
      templates."git-credentials-hutao".content = "https://hutao:${
        config.sops.placeholder."git/forgejo_push_token"
      }@git.hu-tao.dev";
    };
  };
}
