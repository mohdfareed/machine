# Machine application and tests

## Resolution and validation

- A process can load several machines. Keep declarations free of cached
  resolved state. Skip an unsupported module before following its dependencies.
- Validate package declarations before filtering them by platform. Validate
  file sources after applying overrides. Keep `mc validate` and repository checks
  independent of manager availability. Neither may save a selection.
- Preserve `mc deploy system` and filtered deployments. Module filters
  include prerequisites and applicable overrides, but exclude machine-only
  files, packages and scripts. See `config/AGENTS.md` for declaration changes.
- Command docstrings appear in help. Check the rendered CLI and subcommand
  help when changing either. Keep plain values such as `mc show home` usable
  by scripts and detailed tracebacks behind `--debug`.

## Deployment and recovery

- Dry runs must leave the machine untouched, including saved selection,
  manager setup and elevation. Preview all selected packages without probing
  installed packages or running custom commands.
- Check a mapping's source before moving an existing target. Preserve real
  targets and report the recovery path on failure. Reapply source permissions
  even if a link already resolves correctly. On Windows, restrict owner-only
  files to the invoking user and SYSTEM. Fail visibly on ACL errors.
- Keep deploy limited to missing installs. Distinguish Homebrew formulae
  from casks and use structured WinGet IDs. A filtered upgrade still runs
  manager-wide upgrades. Test that distinction when changing package handling.
- Sync must preserve tracked edits, ahead commits and detached checkouts.
  Allow only fast-forward integration, including submodules. Check for
  autostash conflicts even after a successful merge. Stop before refreshing
  the CLI on conflict and preserve recovery stashes.

## Process boundaries

- Use the running checkout and selected machine for `MC_HOME` and `MC_ID`.
  Only bootstrap may take its checkout from inherited `MC_HOME`. Define all
  built-in script variables together in `build_env` and quote values literally
  when generating PowerShell. Never persist the parent process environment.
- Use `app/runtime/shell.py` for child processes. Strip inherited repository
  and diff-tool context without breaking Git authentication. Refresh Windows
  PATH after installs. Keep Unix environment setup quiet and safe before bootstrap.
- Honor Unix shebangs. Use `pwsh -NoProfile -File` without injecting
  `PSModulePath`. Reserve Windows PowerShell for bootstrap and native servicing.
- Run the CLI and package managers as the user. Resolve user paths before
  elevating individual operations with `gsudo --direct`. Preserve terminal
  streams and exit status. Close process-scoped caching on failure too.
- In Git tests, isolate inherited `GIT_*` variables and user and system
  configuration before the first Git command. Test preservation and failure
  paths with disposable repositories.
