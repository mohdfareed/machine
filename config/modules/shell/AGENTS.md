# Shell configuration

## Login and profiles

- Use PowerShell 7 for interactive sessions. Register Homebrew's stable `pwsh`
  path directly on Unix so editors recognize it. Configure `-NoLogo` in terminal
  applications that support startup arguments. Keep POSIX sh for scripts.
- On Windows, configure Scoop `no_junction` before installing PowerShell and
  Carapace. Use Scoop's stable launcher for OpenSSH with `DefaultShellArguments`
  set to `-NoLogo`. Preserve profiles and remote-command arguments.
- Use `powershell_config_dir()` for mapped files and generated environment.
  Respect Unix `XDG_CONFIG_HOME` and redirected Windows Documents.
  Load `env.mc.ps1` and optional `profile.mc.ps1` beside the current user's
  all-hosts profile. Keep `GOPATH` at `~/.go` in the profile.
- Keep history and downloaded modules local. Avoid application helpers, Python
  startup calls and dotenv parsing. Group aliases by purpose, with platform
  checks beside the affected commands.

## Completion and input

- Use PSCompletions for fuzzy Tab completion and help previews. Prefer inline
  rendering for menus, history predictions and fzf pickers to preserve output.
- Preserve fuzzy search and history bindings. Use Carapace where supported and
  native completion elsewhere. Avoid duplicating dynamically available CLI specs.
- Generate `mc --show-completion` from PowerShell so Typer detects the shell.
  Avoid `--install-completion` because it edits the profile and execution policy.
  Templates query mc dynamically and need no regeneration during sync.
- Verify changes in a fresh interactive shell. For editor or SSH issues,
  distinguish account login configuration, terminal arguments and noninteractive
  commands. Test the affected mode before claiming it works.
