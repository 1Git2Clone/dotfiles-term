# Point the templated programs at the colours term-colors-apply renders from
# the live palette (see ~/.local/bin/term-colors-apply).
_tc_state="${XDG_STATE_HOME:-$HOME/.local/state}/term-colors"
export STARSHIP_CONFIG="$_tc_state/starship.toml"
export LG_CONFIG_FILE="$_tc_state/lazygit.yml"
unset _tc_state
