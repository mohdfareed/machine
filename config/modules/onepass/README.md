# 1Password

## Desktop setup

Sign in to the desktop app and open **Settings → Developer**. Enable
**Show 1Password Developer experience** to use the Developer tools.

| Setting | When to enable it |
| --- | --- |
| Use the SSH Agent | Use SSH keys stored in 1Password. |
| Advanced → Generate SSH config file with bookmarked hosts | Use [SSH Bookmarks](https://www.1password.dev/ssh/bookmarks). The managed SSH config includes `~/.ssh/1Password/config`. This stores bookmarked host URLs locally in plain text. |
| Integrate with 1Password CLI | Use the [desktop app to authorize CLI commands](https://www.1password.dev/cli/app-integration). |
| Integrate with MCP clients | Use the `1password-mcp` server configured in Zed. |

Leave **Integrate with 1Password SDKs** and **Provision OpenShell providers**
off unless another tool needs them. Activity recording, key name display,
approval duration and the terminal for SSH URLs are personal preferences.

Setup runs `op signin`. To check access in another terminal, run `op signin`,
approve the desktop prompt if requested, then run `op whoami` in that same
terminal. Service accounts use their own tokens.

On Windows, setup disables the built-in OpenSSH agent so 1Password can use
its socket. Git in WSL uses Windows SSH and the Windows desktop app.

## SSH and Git signing

Use SSH bookmarks to associate a host with a key. [agent.toml](ssh/agent.toml)
controls which keys the agent offers. The [Git settings](git/) select the
public signing key and enable signing for commits and tags. Check the selected
key with `git config --get user.signingkey`.

[GitHub CLI sign-in](../shell/README.md) handles HTTPS access separately.

## Service accounts

Create a service account once for the server. Reuse it across deployments.

1. In the desktop app, open **Developer → View Environments → New environment**.
   Name the [Environment](https://www.1password.dev/environments), save it and
   add the variables the application needs. Keep existing vault items in a
   vault the service account can read.
2. On 1Password.com, open **Developer → Directory → Other** and
   [create a service account](https://www.1password.dev/service-accounts/get-started).
   Grant read access only to the required Environments and vaults.
3. Save the token in 1Password when it appears. Supply it through the
   application's secret prompt. Keep tokens out of Git and shell history.

To change access, create a replacement account with the new permissions.
Verify the replacement works before revoking the old account.
