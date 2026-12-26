# SSH server

Select `ssh` on machines that accept remote logins. For outgoing connections
and host aliases, see the [SSH client](../shell/README.md).

- **macOS** enables Remote Login for administrators and preserves existing
  Remote Login group memberships.
- **Windows** starts OpenSSH automatically, uses PowerShell 7 and reads
  per-user authorized keys even for administrators.

## Grant or revoke key access

1. Check the public key fingerprint with its owner. Add the public key as
   one line in [authorized_keys](authorized_keys), or remove its line to revoke it.
2. Sync the change to every affected machine. Run `mc deploy ssh` on each
   to apply the shared list to the deploying user's `~/.ssh/authorized_keys`.

For access to just one machine, use a separate account with its own authorized
keys. The shared list applies to every machine that deploys `ssh`. Network access
through [Tailscale](../tailscale/README.md) alone does not grant a login.
