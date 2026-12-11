#!/usr/bin/env bash
# Sticky desktop notification when Claude needs the user: a long turn finished
# (Stop) or a question/permission prompt is waiting (Notification, AskUserQuestion).
# Usage: notify.sh start|done|ask   (hook JSON on stdin)
set -uo pipefail
# bb sends its own push notifications for its threads.
[[ -n ${BB_THREAD_ID:-} ]] && exit 0

LONG=60 # seconds a turn must run before "done" is worth interrupting for
# caelestia-shell reads -t 0 as "use the 5s default" and ignores urgency, so
# "sticky" is a timeout long enough to outlast the user (ms).
STICKY=3600000
input="$(cat)"
sid="$(jq -r '.session_id // "x"' <<<"$input")"
stamp="${XDG_RUNTIME_DIR:-/tmp}/claude-turn-$sid"

# caelestia can only tint an icon its own on-container colour, so paint the
# logo in the scheme's secondary per send, when the icon is installed; it
# follows scheme changes. Otherwise the notification daemon's own tint.
icon=claude-symbolic
svg=""
for d in ${XDG_DATA_DIRS:-/usr/local/share:/usr/share} "${XDG_DATA_HOME:-$HOME/.local/share}"; do
  for root in ${d//:/ }; do
    [[ -f $root/icons/hicolor/scalable/apps/claude-symbolic.svg ]] &&
      svg=$root/icons/hicolor/scalable/apps/claude-symbolic.svg
  done
done
scheme="${XDG_STATE_HOME:-$HOME/.local/state}/caelestia/scheme.json"
[[ -f $scheme ]] || scheme="${XDG_CONFIG_HOME:-$HOME/.config}/term-colors/scheme.json"
hex="$(jq -r '.colours.secondary // empty' "$scheme" 2>/dev/null)"
if [[ -n $svg && $hex =~ ^[0-9a-fA-F]{6}$ ]]; then
  # Named by colour: caelestia caches icons by path.
  icon="${XDG_RUNTIME_DIR:-/tmp}/claude-icon-$hex.svg"
  [[ -f $icon ]] || sed "s/fill=\"#444444\"/fill=\"#$hex\"/" "$svg" >"$icon"
fi

case "$1" in
  start) date +%s >"$stamp" ;;
  # Nothing to say when this pane is already on screen.
  done | ask) shell-notify visible && exit 0 ;;&
  done)
    [[ -f $stamp ]] || exit 0
    (($(date +%s) - $(<"$stamp") >= LONG)) || exit 0
    shell-notify notify -u normal -t "$STICKY" -a "Claude Code" -i "$icon" "Done" "${PWD##*/}"
    ;;
  ask)
    msg="$(jq -r '.message // "Waiting for your answer"' <<<"$input")"
    shell-notify notify -u normal -t "$STICKY" -a "Claude Code" -i "$icon" "Needs you: ${PWD##*/}" "$msg"
    ;;
esac
exit 0
