# The AI coding agents: their configs, one MCP catalog rendered for all six
# (mcp/), the MCP servers run once each as user services that every agent
# shares over HTTP, the Claude status line, and workmux. Workstation only.
#
# The servers run as singletons because as stdio servers each agent instance
# started its own copy of all of them, ~290M a time (measured 2026-10-29).
# playwright serves HTTP itself, with a browser context per client; three
# stdio-only servers sit behind mcp-proxy at
# http://127.0.0.1:8932/servers/<name>/mcp; codebase-memory-mcp stays stdio
# (15M, and it indexes the project it is started in).
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  files = import ../lib/files.nix { inherit lib; };
  secrets = config.term.roles.secrets;

  mcp = import ../mcp { inherit pkgs; };
  mcpPaths = [
    ".claude/.mcp.json"
    ".codex/config.toml"
    ".cursor/mcp.json"
    ".grok/config.toml"
    ".config/opencode/opencode.json"
    ".pi/agent/mcp.json"
  ];

  # Missing on a machine without the secrets role, hence the `-`: the servers
  # that need a key then fail on their own, the rest still start.
  llmEnv = config.sops.templates."llm.env".path;

  service = description: exec: {
    Unit.Description = description;
    Install.WantedBy = [ "default.target" ];
    Service = {
      # Bare names resolve off this PATH through env: systemd's own lookup
      # only searches its fixed system directories.
      Environment = "PATH=%h/.local/bin:%h/.npm-global/bin:%h/.nix-profile/bin:/etc/profiles/per-user/%u/bin:/run/current-system/sw/bin:/usr/local/bin:/usr/bin:/bin";
      EnvironmentFile = lib.optional secrets "-${llmEnv}";
      ExecStart = "/usr/bin/env ${exec}";
      Restart = "on-failure";
    };
  };

  # Runs after each render (term-colors-apply's hooks.d): merges the rendered
  # templates/workmux.yaml over workmux's own config.yaml. yq from the store
  # is fine here -- this role never reaches a server.
  workmuxHook = pkgs.writeShellScript "workmux-colours" ''
    conf="''${XDG_CONFIG_HOME:-$HOME/.config}/workmux/config.yaml"
    ours="''${XDG_STATE_HOME:-$HOME/.local/state}/term-colors/workmux.yaml"
    [ -r "$ours" ] || exit 0
    mkdir -p "$(dirname "$conf")"
    if [ -s "$conf" ]; then
      # A temp file of its own: a switch's render and the path unit's can run
      # this at once, and a shared name lets one mv steal the other's file.
      tmp=$(mktemp "$conf.XXXXXX")
      ${lib.getExe pkgs.yq-go} eval-all '. as $i ireduce ({}; . * $i)' "$conf" "$ours" > "$tmp"
      chmod 644 "$tmp"
      mv "$tmp" "$conf"
    else
      install -m644 "$ours" "$conf"
    fi
  '';

  agentTmuxScripts = lib.getAttrs [
    "tmux-claude-tag-pane.sh"
    "tmux-resurrect-save-claude.sh"
    "tmux-resurrect-resume-claude.sh"
    "tmux-resurrect-drop-sidebars.sh"
    "tmux-layout-after-sidebar-remove.py"
  ] inputs.cli-utils.lib.scriptFiles.tmux;
in
{
  config = lib.mkIf config.term.roles.agents {
    term.files =
      files.fromDir ../home/agents
      // lib.genAttrs mcpPaths (path: {
        source = "${mcp}/${path}";
      })
      // {
        # ccstatusline re-reads its settings on every render, so a palette
        # change shows at once: the settings are a template, and the path it
        # reads links to the rendered file. `version` must match the
        # CURRENT_VERSION of whatever npm serves, or every render migrates it.
        ".config/term-colors/templates/ccstatusline.json".source =
          (pkgs.formats.json { }).generate "ccstatusline.json"
            (
              lib.importJSON ../data/ccstatusline.json
              // {
                overrideForegroundColor = "gradient:@primary@,@tertiary@";
              }
            );
        ".config/ccstatusline/settings.json".source =
          config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.local/state/term-colors/ccstatusline.json";
        ".config/term-colors/hooks.d/workmux" = {
          source = workmuxHook;
          executable = true;
        };
      }
      // lib.optionalAttrs secrets {
        # Every shell-launched tool gets the provider keys under the names
        # they already look for. Guarded: the file only exists once sops-nix
        # has run this login.
        ".profile.d/llm-env.sh".source = pkgs.writeText "llm-env.sh" ''
          if [ -r ${llmEnv} ]; then
            set -a
            . ${llmEnv}
            set +a
          fi
        '';
      }
      // files.bin agentTmuxScripts;

    systemd.user.services = {
      mcp-playwright = service "Playwright MCP server" "playwright-mcp --port 8931 --isolated";
      mcp-proxy = service "MCP proxy for the stdio servers" "mcp-proxy --port 8932 --pass-environment --named-server-config ${mcp}/proxy.json";
    };

    term.requirements = {
      required = [
        "node"
        "npx" # ccstatusline, and the proxied servers
        "mcp-proxy"
        "playwright-mcp"
        "codebase-memory-mcp"
      ];
      optional = [
        "claude"
        "opencode"
        "codex"
        "cursor-agent"
        "grok"
        "pi"
        "workmux"
        "openrouter-image-mcp"
        "python3"
      ];
    };
  };
}
