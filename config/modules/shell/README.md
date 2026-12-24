# PowerShell and GitHub

## GitHub authentication

The shell module installs GitHub CLI and configures HTTPS access to GitHub
and Gist. Interactive deployments offer browser sign-in with the `workflow`
scope for editing GitHub Actions.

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

## Machine-specific settings

Declare public environment variables in the `env` property of the
[machine manifest](../../README.md). Keep credentials out of the manifest.

For additional PowerShell settings, create `config/machines/<id>/profile.ps1`.
Run `mc deploy shell` and open a new terminal to load the environment and
optional profile.

## Shortcuts

| Keys   | Action                                               |
| ------ | ---------------------------------------------------- |
| Tab    | Open the inline completion menu, then type to filter |
| Ctrl+R | Search command history                               |
| Ctrl+T | Pick files                                           |
| Alt+C  | Change directories                                   |
| Alt+A  | Search previous command arguments                    |
