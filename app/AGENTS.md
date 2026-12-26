# Machine application and tests

## Command boundaries

- Keep the Typer tree in `app/cli/entry.py`. Register callbacks directly.
  Invocation options live in the CLI context, metadata in the package entry point.
- Keep field and type checks in models, resolution in `app/config/loader.py`
  and full validation in `app/config/validation.py`. Keep derived state out of
  declaration constructors. Pass options and prepared environments explicitly.
- Load declarations afresh. Cached folder imports must carry no resolved state.
  Follow `config/AGENTS.md` for selection, dependencies and script ordering.
- With `validate=True` check package declarations before platform filtering and
  resolved sources and scripts afterward. Both `mc validate` and repository
  checks use the native loader without probing managers or saving a selection.
  Other commands retain checks needed for safe, idempotent execution. Avoid
  startup probes of privacy databases and redundant manager preflights.
- Command docstrings appear in `mc --help`. Check the rendered command list
  and affected subcommand help after editing them.
- Only `deploy`, `upgrade` and `sync` accept `-n` / `--dry-run` after the command.
  Keep Git branch, commit, push and PR operations outside the CLI.

## Deployment invariants

- Setup checks MAS and Scoop availability only to decide whether to install.
  Let actual use surface failures. Maintain the full platform manager list.
- Check sources before touching targets. Preserve existing data and reapply
  declared source modes even for deployed links. Return no changed-status flag.
  On Windows, owner-only ACLs include the invoking user and SYSTEM. Surface ACL
  failures. Elevate only link creation and user ownership assignment for links.
  Repair untrusted links explicitly once from resolved mappings.
- Inventory installed packages once per selected manager in memory. Separate
  formulas and casks, including aliases and tap-qualified names. Use WinGet JSON
  export for matched IDs and `install --no-upgrade` for absent IDs. Avoid table parsing.
  Report skips with `reporting.detail`. Dry runs list all selected installations
  without checking installed packages or custom commands.
- Sync canonical `mohdfareed/machine` main with Git fast-forward-only merge and
  autostash. Allow ahead commits and detached HEAD. Restore tracked edits before
  refreshing the CLI. Stop on Git or restoration failure and preserve conflicting
  stashes. Use Git's fast-forward-only submodule update with `--init --merge`.
  Stop on divergence or conflicting local changes.

## Runtime and execution

- Derive `app.runtime.env.ROOT` from installed code. Only bootstrap uses an
  inherited `MC_HOME` to choose the checkout. Define all built-in machine
  variables together in `build_env` and pass its output to script runners.
  Read saved selection from the app config directory's `machine` file independently
  of inherited variables. Deployment writes public values to `env.mc.ps1` in the
  same directory used for profile mappings, with validated names and literal quoting.
- `build_env` prepares explicit overrides without reading saved selection. Refresh
  host state before lookups and commands, then apply overrides. Drop inherited
  repository and diff-tool context while preserving global Git config and auth.
- Use `app/runtime/shell.py` for subprocesses. Unix delegates PATH resolution to
  the OS. Keep `app/runtime/environment.sh` quiet, read-only, repeatable and safe
  before installs. Windows resolves executables against refreshed registry values
  without loading profiles.
- Execute Unix scripts directly. Leave shebangs to the OS and mode repairs to
  fix tooling. Prefer `pwsh -NoProfile -File` without injecting `PSModulePath`.
  Reserve built-in Windows PowerShell for bootstrap and native servicing.
- Keep Windows CLI and managers unelevated. Resolve user paths first and use
  `gsudo --direct` with explicit arguments for privileged steps. Preserve terminal
  streams and exit codes. Close process-scoped caching even on failure. Never
  enable global caching or launch extra admin windows.

## Reporting and tests

- Route app output, prompts and tracebacks through `app/runtime/reporting.py`.
  Keep consoles private. Use theme colors, bold magenta ▶ headings, green ✓,
  yellow !, red ✗ and dim details. Keep plain values undecorated and framework
  output native. Announce dry runs once with unchanged action messages.
- Stop on first failure. Keep subprocess output attached unless inspecting it.
  Add context for diagnostics or recovery. Give a short red error summary with
  actionable dim recovery steps. Reserve traces and tracebacks for `--debug`.
  Avoid logging, transcripts, callbacks and reporting layers.
- Use named models for structured results and type aliases for complex types.
  Derive internal references and test paths from symbols and metadata.
- Test decisions, preservation, permissions and failures with focused assertions.
  Avoid UI snapshots, personal inventories and framework tests. Isolate Git
  tests from inherited `GIT_*` and user/system config before the first Git call.
