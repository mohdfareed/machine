# Machine declarations

## Choose the owner

Use `config/system/system.py` for the automatic baseline on full loads.
Keep selectable capabilities under `config/modules/` and device choices in
`config/machines/<id>/machine.py` and adjacent resources.

| Module      | Responsibility                                                                               |
| ----------- | -------------------------------------------------------------------------------------------- |
| `shell`     | PowerShell, prompt, CLI tools, Git and SSH client                                            |
| `ssh`       | Inbound OpenSSH, depends on `shell`                                                          |
| `dev`       | Runtimes, desktop editors and terminals. Depends on shell on all platforms.                  |
| `docker`    | Optional Docker Desktop for development on selected Macs and Windows hosts.                  |
| `agents`    | AI desktop apps and command-line tools on selected Macs and Windows hosts.                  |
| `onepass`   | Optional desktop app, CLI, SSH integration and Git signing                                   |
| `tailscale` | Native client on personal hosts only. Keep work machines and WSL excluded.                   |
| `homelab`   | Server, VM provisioning, management link, commands and shared host settings.                 |

WSL uses the baseline, shell and dev without desktop editors or terminal apps.
Where selected, onepass supplies only Git configuration in WSL.
Keep personal editor defaults in `modules/dev/` and workspace settings limited to local associations
and context servers. Use existing SSH with Zed for homelab editing. Enable VS Code
tunnels manually where needed. Remote editing alone never requires deploying dev.

Track the shared public-key allowlist in ssh via `FileMapping`. Keep ordinary
OpenSSH and Git independent of onepass. Never copy private keys, move them to
another agent or automate account enrollment. Windows uses built-in OpenSSH.

## Declare and select

- Export `Module(platforms, files, packages, overrides, depends)` in `module.py` and
  `Machine(modules, files, packages, env)` in `machine.py`. Use imported folders
  such as `from config.modules import dev, shell` for dependencies and selections.
  Use valid Python identifiers and empty `__init__.py` markers in config,
  modules and module/group directories. Keep declarations out of markers.
- Declare platform restrictions on the whole module when possible. Skip
  unsupported modules before traversing dependencies. Keep machine selections
  platform-independent when the host roles are the same.
- Discover `module.py` outside hidden and cache directories. CLI names are
  relative to modules. Match exact dotted names and descendants in discovery
  order, fail on no match and deduplicate prerequisites before dependents.
  Folder references select discovered names without import-origin validation.
- Filtered loads include module overrides and dependencies. Select the baseline
  with `system` alone or alongside other modules. Only full loads include
  machine files, packages and scripts.
- Keep one-use static lists inline, one editable item per line. Keep URLs whole.
  Declare `Package` directly. Use `Platform.is_a()` for platform families.
- Resolve sources beside the declaring module and bundled resources relative
  to their own files. Build paths with `pathlib.Path`. Targets must be absolute
  after expanding `~`. Use Python or platformdirs for platform-specific paths.
  Paths do not interpolate variables. Use `FileMapping(platforms=...)` for
  platform restrictions and `mode=` for source permissions on symlinked files.

## Packages and scripts

- Managers are fixed by host. macOS uses Homebrew and MAS, WSL2 Homebrew,
  Windows WinGet and Scoop. Bootstrap supplies uv through Homebrew or WinGet,
  and gsudo through WinGet. Keep Ubuntu package updates in a WSL-only system
  upgrade script without release upgrades.
- Use manager-specific fields, including `cask=` for macOS casks. Reserve
  package `platforms=` for deliberate restrictions or command-backed packages.
  A matching manager source takes precedence over a custom install command.
  Check `Package.name` for command-backed installs only.
- Deploy missing packages and PowerShell modules. Upgrade runs all `up_cmd`
  entries, including manager-backed ones. `up_cmd=True` reuses `cmd`.
  Keep bundled installers in setup and upgrade scripts.
- Call helpers in `config/scripts/` through `MC_SCRIPTS` from the scripts that
  need them. Helpers run on demand, can be called multiple times and must
  propagate failures to the caller.
- Discover scripts under `scripts/`. Use `.sh` on Unix and `.ps1` or `.py`
  across platforms. Tags such as `.mac` and `.win` narrow selection.
  Run manager setup, `init_` prerequisites, files, packages, then normal scripts.
  Reserve `up_` for upgrade and `_` for helpers. Each script checks prerequisites
  and current state independently. Keep no execution history.
- Use LF for Unix shell files and ShellCheck configuration. Write POSIX `/bin/sh`
  and check fallible commands before piping. Scripts inherit the prepared environment.
  Keep Windows elevation narrow and use gsudo.
- Set only public strings or paths in `Machine.env`. Leave the built-in
  variables listed in `README.md` to `build_env`.
  Redeploy after changes. Never snapshot inherited variables or load private
  dotenv files. Keep secrets in 1Password and the consuming application.
- For homelab work, read `config/modules/homelab/AGENTS.md` before proceeding.
