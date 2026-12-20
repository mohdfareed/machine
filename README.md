# Machine Configuration & Setup

Use `mc` to install packages, link dotfiles and run setup scripts for a
machine. For self-hosted services, see the [homelab setup](https://github.com/mohdfareed/homelab).

## Requirements

- Windows: [App Installer](https://learn.microsoft.com/en-us/windows/package-manager/winget/)

## Bootstrap

Bootstrap installs the checkout and CLI, then asks which machine to deploy
if none is selected. The default checkout is `~/.machine`. Set `$env:MC_HOME`
first to choose a different checkout.

### macOS

Run in a POSIX shell.

```sh
# MC_HOME=~/.machine
repo="https://raw.githubusercontent.com/mohdfareed/machine/main"
curl -LsSf "$repo/scripts/bootstrap.sh" | sh -s -- --deploy
```

### Windows

Run in PowerShell.

```powershell
$repo = "https://raw.githubusercontent.com/mohdfareed/machine/main"
$script = Invoke-RestMethod "$repo/scripts/bootstrap.ps1"
& ([scriptblock]::Create($script)) -Deploy
```

Restart the shell after bootstrap so `mc` is on `PATH`. If you move the
checkout, [reinstall the CLI from its new location](app/README.md).

### WSL2

After deploying Windows, run these commands in PowerShell with Ubuntu as
the default WSL distribution. Select the same machine ID as on Windows.

```powershell
Set-Location (mc show home)
wsl -- sh ./scripts/bootstrap.sh --deploy
```

On WSL2, `mc upgrade` updates both Homebrew and Ubuntu system packages.

## Usage

```powershell
mc show          # Inspect the selected machine
mc deploy -n     # Preview setup
mc deploy        # Apply the selected machine's configuration
mc deploy shell  # Apply only the shell module and its prerequisites
mc upgrade       # Upgrade packages and run maintenance scripts
mc sync          # Integrate main and refresh the CLI
```

Use `-n` or `--dry-run` after `deploy`, `upgrade` or `sync` to preview.
For diagnostic traces and tracebacks, use `mc --debug deploy -n`.

## Post-installation

- **Tailscale** — Sign in to reach connected machines over SSH using the keys
  stored in 1Password.
- **1Password** — On machines using `onepass`, sign in and open Developer
  settings. Enable **SSH Agent**, **Generate SSH config files with bookmarked
  hosts** and **Developer Integrations**. Restart 1Password so its SSH agent
  can take over.
