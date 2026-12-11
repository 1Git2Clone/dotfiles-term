# Sourced by ~/.zshrc on machines with the agents role.

# Claude Code reads user-scope MCP servers only from ~/.claude.json, which is
# its own mutable state, so the generated ~/.claude/.mcp.json goes in by flag.
claude() {
  command claude --mcp-config "$HOME/.claude/.mcp.json" "$@"
}
