#!/usr/bin/env bash
# pre-commit: each file given is a sops file whose every leaf value is
# ENC[...]. Catches a plaintext secrets.yaml, or a key added by hand after
# `sops` ran.
set -euo pipefail
rc=0
for f; do
  if ! grep -q '^sops:' "$f"; then
    echo "$f: not a sops file"
    rc=1
    continue
  fi
  # Leaf values above the sops: metadata block that are not ENC[...].
  if bad=$(sed '/^sops:/,$d' "$f" | grep -nE '^ *[^ #:]+: +[^ ]' | grep -v 'ENC\['); then
    echo "$f: plaintext values:"
    printf '  %s\n' "${bad%%:*}"
    rc=1
  fi
done
exit "$rc"
