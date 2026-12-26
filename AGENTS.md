# Dev Machine (mc)

Personal bootstrap and dotfile manager for Apple Silicon macOS, Windows and
Ubuntu WSL2. Linux containers are independent of host support.

## Start here

- For operational work, identify the actual host and compare its state with the
  selected manifest. A declaration alone does not prove deployment.
- **Homelab requires review and explicit approval.** Before SSH, deployment or
  any live change, the owner must review the repository changes and explicitly
  approve deployment. Local review can proceed without contacting the host.
- Inspect only relevant state. Never print credentials, read private keys into
  the app, or commit secrets, tokens, histories, caches or generated local data.
  Keep 1Password optional for ordinary Git and SSH. Gleason prohibits it.
- Preserve user edits, staged changes, recovery copies and runtime data. Keep
  `archive/` intact and out of checks and automatic fixes. Configuration repairs
  and data transfers are separate from routine deployment.

## Find the relevant instructions

Read each applicable guide before editing, including when starting at the root.
For cross-cutting changes, follow both the declaration and implementation guides.

| Working on | Read |
| --- | --- |
| CLI, resolution, deployment, runtime or app tests | `app/AGENTS.md` |
| Modules, manifests, packages, files or setup scripts | `config/AGENTS.md` |
| PowerShell, login shells or completions | `config/modules/shell/AGENTS.md` as well |
| Homelab, including local review | `config/modules/homelab/AGENTS.md` in the separate submodule |

Use `.agents/skills/machine-troubleshooting/SKILL.md` for live discrepancies
and `.agents/skills/machine-deployment/SKILL.md` for deployment, upgrade or sync.
For homelab work, read the matching skill under the submodule's `.agents/skills/`
directly. If the checkout is missing, report the gap before any host action.

## Verify changes

- Run `./scripts/check.py` on Unix or `uv run --no-sync python scripts/check.py`
  on Windows. Checks are non-mutating. Use `uv run mc --help` for the dev CLI.
- Only for requested pre-commit preparation, use `./scripts/fix.py` or
  `uv run python scripts/fix.py` on Windows. It upgrades and syncs dependencies,
  fixes spelling without renaming files, formats, lints and normalizes script modes.
- Keep checks and fixes independent of machine selection, deployment managers
  and Full Disk Access. Group tools into 4–6 scripts in `scripts/checks/`.
  Use named CI steps, native output and pytest artifacts.
- Permanent tests cover `app/` business logic only. Use temporary mocked checks
  for configuration, manifests, setup and bootstrap. Use `mc validate -m ID`
  for native configuration checks. Verify Windows compatibility
  for file, path and script changes. State which platforms actually ran.
- Inspect equivalent cases and both staged and unstaged diffs. Verify the
  affected workflow, review the final diff and report unresolved cases.

## Design and code

- Follow established patterns. Fix the owning mechanism and keep changes
  focused on demonstrated needs. Avoid speculative layers and trivial wrappers.
- Shared tools belong in modules, host choices in manifests, orchestration in
  `app/`. Standalone services own their code, dependencies, tests and docs.
  Preserve Docker Compose Dependabot configuration here.
- Prefer cross-editor policy in shared tool configuration such as `pyproject.toml`.
  Keep editor tasks portable with shell builtins or repo-managed commands.
- Keep substantive code in its own language and shell entrypoints thin.
  Preserve existing setup phases, messages and behavior during focused edits.
  Reuse existing icon assets.
- Handle skips and failures early, preserving cleanup. Give collections of
  names a descriptive variable with one item per line before iterating.
- Put public interfaces first, document them concisely and prefix private
  helpers with `_`. Explain non-obvious internal decisions with comments.
- Separate meaningful steps with blank lines and brief action comments.
  For section markers, put `MARK: Title` between commented `=` borders of
  79 characters including indentation and the language's comment prefix.

## Maintain guidance

- Keep only durable decisions that change future work. Update the narrowest
  existing guide, consolidate duplicates and remove obsolete rules. Keep
  session history out of the repo. Use Codex memories for cross-session context
  and `.agents/skills/` for reusable workflows. Keep portable tool settings with
  their owning module.
- Update documentation when requested or when behavior invalidates it.
  Describe current behavior only. Keep agent rules out of owner READMEs.
- Before handing off a change, read each affected function and guide without
  the diff. Check that the summary describes the whole operation, its result
  and any consequential side effects. Put the reason for an exception beside
  the branch that needs it. Drop remarks that only explain the latest edit.
- Trace documented commands through their entry points. Verify required
  arguments, defaults, scope and side effects against the code. Use help or
  a disposable example when running the real command would change user data.
- Preserve owner-written commands, tables, diagrams and structure. Ask before
  deleting or reorganizing them unless requested. Keep setup, usage and
  troubleshooting local to the relevant system. Include only necessary manual
  prerequisites and useful examples. Avoid reminder scripts, duplicate inventories,
  navigation blocks and section links. Use Mermaid for diagrams. Keep the
  minimal manifest and deployment example useful to the owner.
- Put spelling exceptions in `pyproject.toml` under `tool.typos`. Keep Markdown
  free of inline spellchecker directives. Omit details that change no decision.
