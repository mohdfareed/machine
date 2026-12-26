# Shell configuration

## Login and profiles

- Keep PowerShell 7 as the interactive shell. Register the stable Homebrew
  `pwsh` path directly on Unix so editors recognize it. On Windows, configure
  Scoop `no_junction` before PowerShell and Carapace installs. Use the stable
  launcher for OpenSSH and keep remote command arguments intact.
- Use `powershell_config_dir()` for both mappings and generated files. Respect
  XDG paths and redirected Windows Documents. Keep history, downloaded modules
  and credentials local. Avoid Python, dotenv parsing and network requests
  during profile startup.
- For editor or SSH failures, reproduce the actual launch mode and arguments.
  A successful interactive shell doesn't verify an editor's environment probe.

## Completion boundaries

- Link `pwsh/completions/` as `completions/picker/`. Setup sources every
  top-level `completions/*.ps1` as a generated completer. Generate
  `mc --show-completion` from PowerShell. `--install-completion` can edit
  the profile and execution policy.
- Preserve native `TabExpansion2` for other consumers. Register Carapace
  before generated completers and bind Tab last. Keep picker changes local
  to Tab so PSFzf history and path shortcuts keep working.
- Preserve one row per match in input order. Insert the original completion
  by index, even when help resolves an alias or reformats a description.
  Carapace can label flags, paths and subcommands alike as `ParameterValue`.
- Use local help only. Public `mc` manuals describe unrelated tools. Never
  execute a suggestion to obtain help, evaluate expressions, or serialize
  arbitrary variables or sensitive file contents. Only explicitly public
  values may enter fzf input, even when the preview is closed.

## Verify affected interactions

- Test changed bindings in a fresh interactive shell. For picker layout,
  try `ls -` in narrow and wide color terminals and at the bottom row.
  Toggle help with Ctrl+/, scroll without changing selection, cancel and type
  again. Check for stray prompts, gaps and lost input.
- For matching and insertion, try paths with spaces through `ls ` and `cd `,
  parameter help with `gci -` and Shift+Tab's native menu. Searching `git `
  for `introduced bug` should insert `bisect`.
- For preview changes, use mock secrets and inspect the rows sent to fzf,
  including rows for variables. Check an unknown help topic too.
