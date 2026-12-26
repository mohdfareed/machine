# Machine declarations

## Choose the scope

- Put defaults required by every host in `config/system/`. Reserve the name
  `system` for this baseline. Keep selectable capabilities in `config/modules/`
  and device choices in `config/machines/<id>/`. Put personal editor defaults
  in `config/modules/dev/` and keep workspace settings project-specific.
- Keep Docker Desktop optional for developers. The homelab server runs
  Docker independently. Remote editing over SSH doesn't require installing
  `dev` on the remote host.
- Keep WSL free of desktop apps. Where `onepass` is selected, WSL Git uses
  Windows SSH and the Windows signing helper. Keep Tailscale on native
  personal hosts only. Use built-in OpenSSH on Windows. Manage only public
  keys and leave account enrollment to the owner.
- Prefer a module's `platforms` and `depends` over repeating platform checks
  or prerequisites in manifests. Keep package markers (`__init__.py`) empty.
  A filtered deploy may omit `system`, so diagnose missing prerequisites
  without silently provisioning unrelated features.

## Files, packages and scripts

- Resolve bundled sources beside their declaration. Use absolute targets
  or `~/` paths. Paths don't interpolate variables. Set `FileMapping.mode`
  with care because permissions apply to the linked source.
- Keep `config/modules/agents/instructions.md` suitable for every repository,
  including work projects. All three user instruction paths link to this
  public file, so editing through a link changes the shared source.
- Use manager-specific package fields. A matching manager source takes
  precedence over `cmd`, while `up_cmd` still runs on upgrade. Keep WSL
  package maintenance separate from distribution release upgrades.
- Put discovered entry points directly in `scripts/`. Use `init_` only for
  prerequisites needed before links and packages, `up_` for upgrades and
  `_` for helpers. Keep scripts repeatable from current host state.
  Invoke shared helpers through `MC_SCRIPTS` and propagate their failures.
- Use POSIX `sh` with LF endings for Unix setup. Check fallible commands
  before piping. Limit Windows elevation to the privileged operation.
- Only declare public, literal values in `Machine.env`. Deployment writes
  them to the shell profile directory. Keep secrets in the consuming app
  or its credential store.
