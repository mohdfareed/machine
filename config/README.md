# Machine configuration

Use a machine manifest for host-specific choices and a module for shared setup.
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
mc validate -m <id>   # Check configuration and manager availability
mc deploy -m <id> -n  # Preview without changing the saved machine
mc deploy -m <id>     # Save the selection and deploy
```

Windows and Ubuntu on WSL2 share a manifest. Use `Platform.WSL` to select
WSL-specific modules and keep desktop applications on Windows.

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

Place scripts directly in `config/modules/<name>/scripts/` or
`config/machines/<id>/scripts/`. Only top-level scripts are discovered.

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
