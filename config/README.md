# Machine configuration

Use a machine manifest for host-specific choices and a module for shared setup.
Full deployments automatically include the [system baseline](system/system.py).
Use `mc deploy system` for the baseline and its prerequisites alone.
Targeted deployments such as `mc deploy docker` skip the baseline unless
you include it explicitly with `mc deploy system docker`.

On Windows, `system` sets up WSL. Docker checks for it before installation.
`./scripts/check.py` validates all machines on the current platform.
Paths below are relative to the repository root.

## Add a machine

Create `config/machines/<id>/machine.py`. A minimal manifest selects the shell
module and its dependencies.

```python
from app.config.models import Machine
from config.modules import shell

manifest = Machine(modules=[shell])
```

Replace `<id>` with the machine directory name. Run these commands on the
target platform after [installing the CLI](../README.md).

```powershell
mc show -m <id>       # Inspect the resolved manifest
mc validate -m <id>   # Check configuration for the current platform
mc deploy -m <id> -n  # Preview without changing the saved machine
mc deploy -m <id>     # Save the selection and deploy
```

Windows and Ubuntu on WSL2 share a manifest. Declare platform support in
each module so both environments can use the same module list.

## Add a module

Create `config/modules/<name>/module.py` and an empty `__init__.py` beside it.
Use valid Python identifiers for directory names and avoid Python keywords.

```python
from app.config.models import Module

module = Module()
```

Import the folder in the machine manifest and add it to `modules`. Run
`mc deploy <name>` on the selected machine. Use `depends` for modules that
must run first.

Use `Module(platforms=[Platform.MAC, Platform.WIN])` for desktop-only setup.
Import `Platform` from `app.config.models`. Omitting `platforms` allows all
hosts. An empty list disables the module. A skipped module contributes no
files, packages, overrides, scripts or dependencies. A filtered deployment
must match at least one available module per requested name.

For nested modules, add an empty `__init__.py` to each grouping folder.
`config/modules/<group>/<name>/module.py` has the CLI name `<group>.<name>`.
Selecting a group includes its descendants, including newly added modules.

## Packages, files and overrides

- Add `Package` entries to `packages`. For example,
  `Package(name="gh", brew="gh", winget="GitHub.cli")` selects the host's
  package source. Use `cask=` for Homebrew casks.
- Use `FileMapping` in `files` to link a source beside the declaration to an
  absolute target or a path starting with `~`.
- Declare optional machine files in a module's `overrides`. For example, the
  [shell module](modules/shell/README.md) picks up `config/machines/<id>/profile.ps1`.
- Run a full `mc deploy` for machine-only packages, files and scripts.
  A filtered deploy includes module dependencies and their applicable overrides.

## Scripts

Put local scripts directly in the `scripts/` directory beside `system.py`,
`module.py` or `machine.py`. Only top-level scripts are discovered.

Scripts inherit the host environment and the selected machine's `Machine.env`.
[`build_env`](../app/runtime/env.py) sets these built-in variables last.
Deployment also saves the machine and built-in variables in `env.mc.ps1`
for new PowerShell sessions.

| Variable     | Value                                               |
| ------------ | --------------------------------------------------- |
| `MC_ID`      | Selected machine ID                                 |
| `MC_HOME`    | Absolute path to the checkout running `mc`          |
| `MC_SCRIPTS` | Absolute path to `config/scripts/` in that checkout |

Call reusable helpers from `MC_SCRIPTS` where their work is needed.

```powershell
& "$env:MC_SCRIPTS/enable_features.ps1" -Features 'Microsoft-Hyper-V-All' -All
```

For an administrator-only step, accept `[switch]$Admin` and call
`elevate.ps1` after checking what the current user can do. Pass public
values explicitly across UAC. Use Windows PowerShell for capability installs.

```powershell
param([switch]$Admin, [string]$Scripts = $env:MC_SCRIPTS)
$ErrorActionPreference = 'Stop'

if (!$Admin) {
    & "$Scripts/elevate.ps1" -Script $PSCommandPath -Shell WindowsPowerShell -Arguments @('-Scripts', $Scripts)
    return
}

& "$Scripts/install_capabilities.ps1" -Capabilities 'OpenSSH.Server~~~~0.0.1.0'
```

Only the calling scripts appear in previews. Helpers run each time a
caller invokes them, so check existing state before making changes.

`.sh` runs on Unix. Untagged `.py` and `.ps1` run on all supported platforms.
Tags narrow selection, as in `setup.mac.sh` or `setup.mac.win.ps1`.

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
| `_`     | Helper, never auto-executed      |
| None    | Every deployment, after packages |
