# Developing mc

Run commands from the repository root with `uv` installed. The CLI runs
directly from the checkout without a separate bootstrap.

## Run and check

| Task                                       | macOS and WSL2        | Windows PowerShell                         |
| ------------------------------------------ | --------------------- | ------------------------------------------ |
| Show CLI help                              | `./scripts/mc --help` | `uv run mc --help`                         |
| Check without modifying files              | `./scripts/check.py`  | `uv run --no-sync python scripts/check.py` |
| Update dependencies, apply fixes and check | `./scripts/fix.py`    | `uv run python scripts/fix.py`             |

Run `uv sync` before checking a new checkout. Checks and fixes exclude
historical configurations in `archive/`.

## Deploy

To deploy a new release:

1. Run and fix checks: `./scripts/fix.py`
2. Run release script: `./scripts/release.py`
3. Push release tag: `git push --atomic origin main v<version>`

## Install from a local checkout

After moving or cloning the repository, point `MC_HOME` at the checkout
and rerun bootstrap without the deploy flag. This reinstalls the editable
CLI and leaves the selected machine configuration in place.

### macOS and WSL2

```sh
MC_HOME="$PWD" ./scripts/bootstrap.sh
```

### Windows

```powershell
$env:MC_HOME = (Get-Location).Path
./scripts/bootstrap.ps1
```

Open a new terminal and run `mc show home` to verify the checkout path.
