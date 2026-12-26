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

1. Push the changes you want to release to `main`.
2. Open the [Release workflow](https://github.com/mohdfareed/machine/actions/workflows/release.yml)
   and select **Run workflow**.
3. Choose `main` and the version increment (`patch`, `minor` or `major`),
   then select **Run workflow**.

The workflow prepares the version commit and tag, runs checks on macOS and
Windows, then publishes the commit, tag and GitHub release with generated notes.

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
