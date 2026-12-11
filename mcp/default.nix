# The six agents' MCP configurations and the local proxy's server list, from
# one catalog (servers.py). Built here, at eval of the workstation home; the
# output is plain JSON/TOML.
{ pkgs }:
let
  python = pkgs.python3.withPackages (ps: [ ps.tomli-w ]);
in
pkgs.runCommand "agent-mcp-configs" { nativeBuildInputs = [ python ]; } ''
  python ${./.}/render.py $out
''
