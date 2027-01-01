# PowerShell, GitHub and SSH

## GitHub authentication

The shell module installs GitHub CLI and configures HTTPS access to GitHub
and Gist. Interactive deployments offer browser sign-in with the `workflow`
scope for editing GitHub Actions. Sign in once per user and environment,
including WSL. Git uses the active GitHub CLI account for fetch and push,
even for existing `git@github.com:` and `ssh://git@github.com/` remotes.
SSH signing and connections to other hosts keep their own settings.

If you skipped sign-in, run this once and approve the browser request.

```powershell
gh auth login --hostname github.com --git-protocol https --web --scopes workflow
```

If a push is rejected for missing `workflow` permission, refresh the existing
login and check the granted scopes before retrying.

```powershell
gh auth refresh --hostname github.com --scopes workflow
gh auth status --hostname github.com
```

## SSH client

On Windows, `shell` installs the built-in OpenSSH Client if needed. Only the
`ssh` module enables incoming connections.

Put local host aliases in separate files under `~/.ssh/config.d/`. The managed
`~/.ssh/config` includes every file there. Run `ssh -G HOST` to inspect the
resolved settings without connecting.

Ordinary SSH works with local keys. For keys stored in 1Password, enable the
[SSH agent](../onepass/README.md). To accept connections on this machine,
see [SSH server setup](../ssh/README.md).

## Machine-specific settings

Declare public environment variables in the `env` property of the
[machine manifest](../../README.md). Keep credentials out of the manifest.

For additional PowerShell settings, create `config/machines/<id>/profile.ps1`.
Run `mc deploy shell` and open a new terminal to load the environment and
optional profile.

## Shortcuts

| Keys      | Action                                           |
| --------- | ------------------------------------------------ |
| Tab       | Complete a single match or search names and help |
| Ctrl+/    | Toggle the detailed preview on the right         |
| Ctrl+U/D  | Scroll the preview up or down half a page        |
| PgUp/PgDn | Scroll the preview up or down a full page        |
| Shift+Tab | Open PowerShell's built-in menu at the prompt    |
| Ctrl+R    | Search command history                           |
| Ctrl+T    | Pick files                                       |
| Alt+C     | Change directories                               |
| Alt+A     | Search previous command arguments                |
