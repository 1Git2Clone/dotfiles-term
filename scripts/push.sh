# Copy the server tree to hosts and install it there: `nix run .#push --
# [--uninstall] user@host...`. Run by the flake's push app, which sets TREE.
#
# Needs only ssh, tar and bash on the host -- no Nix. The tree goes to
# ~/.local/share/dotfiles-term/incoming, and install.sh (see there) decides
# whether it becomes current; -t, so it can ask you about collisions.
uninstall=0
if [[ ${1:-} == --uninstall ]]; then
  uninstall=1
  shift
fi
(($#)) || {
  echo "usage: push [--uninstall] user@host..." >&2
  exit 1
}

# Expanded here, on purpose, in every remote command below: a fixed path,
# relative to the remote $HOME (hence each `# shellcheck disable=SC2029`).
dir=.local/share/dotfiles-term
status=0
for host in "$@"; do
  echo "── $host"
  if ((uninstall)); then
    # shellcheck disable=SC2029
    ssh -t "$host" "bash $dir/current/install.sh --uninstall" || status=1
    continue
  fi
  # A stale incoming/ from an interrupted push is replaced, never merged.
  # shellcheck disable=SC2029
  if tar -C "$TREE" -cf - . |
    ssh "$host" "rm -rf $dir/incoming && mkdir -p $dir/incoming && tar -C $dir/incoming --no-same-owner -xf - && chmod -R u+w $dir/incoming"; then
    # shellcheck disable=SC2029
    ssh -t "$host" "bash $dir/incoming/install.sh" || status=1
  else
    echo "copying to $host failed" >&2
    status=1
  fi
done
exit "$status"
