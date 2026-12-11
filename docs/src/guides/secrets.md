# Secrets

`secrets/secrets.yaml` holds only what the terminal needs (see
`secrets/secrets.example.yaml`). It is encrypted to the same two age
recipients as nixos-dotfiles (`.sops.yaml`). To create it from that repo's
file, re-encrypt a subset of it. Copying the `ENC[...]` blocks across doesn't
work: each value is encrypted with its own file's data key and key path, and
`sops.mac` covers the whole file.

```sh
nix develop -c bash -c '
  export SOPS_AGE_KEY_FILE=~/.sops-nix/key.txt
  sops decrypt ../nixos-dotfiles/secrets/secrets.yaml |
    yq "{\"llm\": .llm, \"git\": {\"forgejo_push_token\": .git.forgejo_push_token}}" |
    sops encrypt --filename-override secrets/secrets.yaml \
      --input-type yaml --output-type yaml /dev/stdin > secrets/secrets.yaml'
```

The plaintext only passes through the pipe and is never written to disk. On
activation, sops-nix's user service decrypts the secrets into
`$XDG_RUNTIME_DIR` and links `~/.config/sops-nix/secrets` to them. The modules
read the rendered paths from `config.sops.templates.*.path`. Until
`secrets/secrets.yaml` exists, the workstation home doesn't build (the server
tree doesn't need it).

The pre-commit hooks refuse a commit where any value in `secrets/` is not
encrypted.
