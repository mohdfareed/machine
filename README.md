# Machine Configuration & Setup

Cross-platform machine setup and management. Shared modules define packages,
dotfiles, and setup scripts; per-machine manifests select the desired modules
and any per-machine configuration/overrides.

The `mc` CLI deploys a machine, upgrades it, syncs with canonical `main`, and
inspects the resolved configuration.

The [homelab](https://github.com/mohdfareed/homelab) configuration extends the setup to
manage self-hosted services. It manages Docker-based servers setup,
configuration, and service deployment.

## Requirements

- macOS M1+, Windows, or Ubuntu on WSL2
- [App Installer](https://learn.microsoft.com/en-us/windows/package-manager/winget/) (Windows)

## Bootstrap

Install the repository and CLI:

```sh
# unix
repo="https://raw.githubusercontent.com/mohdfareed/machine/main"
curl -LsSf $repo/scripts/bootstrap.sh | sh -s -- --deploy
```

```powershell
# powershell
$repo = "https://raw.githubusercontent.com/mohdfareed/machine/main"
$script = irm $repo/scripts/bootstrap.ps1
& ([scriptblock]::Create($script)) -Deploy
```

Restart the shell afterward to make `mc` available on `PATH`.

By default, the repo is deployed to `~/.machine`. Set `MC_HOME` before
bootstrapping to change it. To re-deploy at a different path and reinstall `mc`:

1. After moving the checkout,
2. set `MC_HOME` to its new path, and
3. rerun `./scripts/bootstrap.sh` (or `./scripts/bootstrap.ps1`).

### WSL

To set up Ubuntu on WSL2, run the following after a Windows machine is deployed:

```powershell
cd (mc show home)
wsl -- sh ./scripts/bootstrap.sh --deploy
```

On WSL, `mc upgrade` updates Homebrew and Ubuntu system packages.
Native Linux and WSL1 are not supported.

## Usage

```powershell
mc deploy [mods...]  # Deploy all or the selected modules to the machine
mc upgrade           # Upgrade installed packages and run upgrade scripts
mc sync              # Integrate canonical main and refresh the CLI
mc show              # Inspect resolved configuration
```

`mc deploy -n` previews deployment without making changes. `-n`/`--dry-run` also
applies to `upgrade` and `sync`. Add `--debug` to show exception tracebacks.

### Machines

Create `config/machines/<id>/machine.py`:

```python
from app.config.models import Machine
from config.modules import shell

manifest = Machine(
    modules=[shell],
)
```

> **NOTE:** A Windows machine's manifest is also used during the WSL deployment.
> Ensure the manifest configures WSL using the appropriate platform flags.

Replace `<id>` below with the machine name:

```powershell
mc show -m <id>      # Inspect the resolved manifest
mc deploy -m <id>    # Set machine selection and deploy
mc validate -m <id>  # Validate machine configs and modules
```

Packages are handled based on the OS:

- Homebrew + MAS on macOS,
- WinGet + Scoop on Windows,
- and Homebrew on WSL2.

#### Shell

Declare public environment variables in the manifest's `env` property.
Redeploy after changing these variables, then open a new terminal.

The shared PowerShell profile automatically loads machine-specific settings
from `config/machines/<id>/profile.ps1` when present.

Tab opens an inline completion menu; type to fuzzy-filter matches.
Ctrl+R searches history, Ctrl+T picks files, Alt+C changes directories,
and Alt+A searches history arguments in a fuzzy finder.

### Modules

Create `config/modules/<name>/module.py` and an empty `__init__.py` beside it:

```python
from app.config.models import Module

module = Module()
```

To deploy a specific module, import its folder into the manifest's `modules`
list, then `mc deploy <name>` to set up that module on the selected machine.

CLI arguments use dotted names relative to `config/modules/`:
`config/modules/<group>/<name>/module.py` becomes `<group>.<name>`.
The shared modules remain `shell`, `dev`, etc., not `modules.shell`.
Discovery recursively finds the reserved `module.py` filename, **folder names
must be valid Python identifiers, not keywords.**

With `from config.modules import terminal`, `modules=[terminal]` includes all modules
under that grouping folder, including newly added ones. Grouping folders also
need an empty `__init__.py`. **Import folders, not their `module.py` files.**

### Scripts

Create scripts directly in `config/modules/<name>/scripts/` or `config/machines/<id>/scripts/`.
Top-level `.sh`, `.py`, and `.ps1` files are auto-discovered.

`.sh` scripts run only on Unix, never on Windows. Untagged `.py` and `.ps1`
scripts run on all platforms. Tags narrow that selection, e.g. `setup.mac.sh`:

| Tag     | Runs on     |
| ------- | ----------- |
| `.mac`  | macOS       |
| `.unix` | macOS, WSL2 |
| `.win`  | Windows     |
| `.wsl`  | WSL2        |

| Prefix  | When it runs                     |
| ------- | -------------------------------- |
| `init_` | Before dotfiles and packages     |
| `up_`   | Only during `mc upgrade`         |
| `_`     | Helper; never auto-executed      |
| None    | Every deployment, after packages |

### Secrets

On machines selecting `onepass`, sign in and enable **SSH Agent**, **Generate
SSH config files with bookmarked hosts**, and **Developer Integrations** in
Developer settings. Restart 1Password after this handoff so
its SSH agent can take over.

Sign in to Tailscale to SSH into connected machines using keys stored in 1Password.

## Development

Historical machine configurations in `archive/` are reference-only
and excluded from checks and automatic fixes.

```powershell
./scripts/mc --help       # Run without bootstrapping
./scripts/fix.py          # Install/upgrade dependencies, auto-fix, and check
./scripts/check.py        # Validate without modifying files
./scripts/bootstrap.sh    # Install the dev build (symlinked)
```

On Windows, use:

```powershell
uv run mc --help
uv run python scripts/fix.py
uv run --no-sync python scripts/check.py
uv run --no-sync python scripts/bootstrap.sh
```
