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

- `pwsh/profile.ps1` loads `pwsh/completions/setup.ps1` before `pwsh/aliases.ps1` and
  the optional machine profile. Check the final binding in a fresh shell.
  PSReadLine owns editing and inline predictions. PSFzf handles history and
  path shortcuts. Tab calls fzf directly, so scope menu changes to Tab.
- Link `pwsh/completions/` as `completions/picker/`. Only generated completers
  belong directly under `completions/`, where setup loads every `.ps1` file.
- Register Carapace first, tool-generated completers next and Tab last so
  generated scripts cannot replace the binding. Use native completion where
  available. Keep `TabExpansion2` unchanged for editors and other consumers.
  Prefer upstream descriptions over maintaining lists of flags or commands.
- Generate `mc --show-completion` from PowerShell so Typer detects the shell.
  Avoid `--install-completion` because it edits the profile and execution policy.
  Templates query mc dynamically and need no regeneration during sync.
- `pwsh/completions/help.ps1` enriches matches with local help. Resolve command
  and parameter aliases for lookup only. Preserve one row per match in input
  order so fzf's index selects the original completion text. Preserve ANSI
  styles for `--ansi` while flattening embedded tabs and newlines.
- `pwsh/completions/preview.ps1` runs in a separate PowerShell process without
  the profile. Each row contains a label, a searchable description and
  one JSON field for the preview. For missing cmdlet help, check
  `Get-Help` and the `Update-Help` steps in `scripts/pwsh.ps1` and
  `scripts/up_pwsh.ps1` before changing the picker.
- Use cached Tealdeer examples and local manuals for executables. Never run
  arbitrary completions for help. The managed machine CLI has its own help
  because public `mc` pages refer to other tools. Keep downloads out of Tab.
- Treat completion kinds as hints. Carapace returns paths, flags and
  subcommands as `ParameterValue`. Look up the first literal subcommand.
  Keep the small wrapper map in `completions/help.ps1` aligned with `aliases.ps1`.
  Use provider tooltips for language constructs and .NET members. Avoid
  scanning assemblies or interpreting arbitrary functions to generate help.
  Only include explicitly public shell values from `_VariableHelp` in rows.
  Never evaluate expressions or serialize arbitrary variables. Test that
  mock secrets are absent from fzf input even with the preview closed.
  Keep sensitive file contents out of previews.
- Keep names and descriptions searchable together so users can find a command
  by purpose. Open help or a one-level folder tree on the right on demand.
  Use the space below the input and leave mouse scrolling to the terminal.
  If fzf scrolls the prompt up, redraw at its new row to avoid blank gaps.

## Interactive verification

- Verify changes in a fresh interactive shell. For editor or SSH issues,
  distinguish account login configuration, terminal arguments and noninteractive
  commands. Test the affected mode before claiming it works.
- For Tab changes, use a color terminal with `NO_COLOR` unset. Try `ls -`
  with the managed alias in narrow and wide windows. Check that the command
  stays visible, colors render cleanly and Ctrl+/ toggles readable help.
  Repeat at the bottom of a full terminal. Cancel and type another command
  to check for duplicate prompts or gaps. Test folder names with spaces
  through both Carapace (`ls `) and native PowerShell (`cd `).
- Search `git ` completions for `introduced bug` and confirm Enter inserts
  `bisect`. Check parameter help through `gci -`, Esc cancellation and
  Shift+Tab's native menu. Keep shortcut descriptions in `README.md` current.
- For preview changes, scroll long examples in both directions without
  moving the selection. Check command names, aliases, flags, subcommands,
  files and folders, then exercise member signatures, variables, types,
  namespaces, keywords, history and plain text with temporary mock results.
  Include an unknown documentation topic and a missing optional tool.
