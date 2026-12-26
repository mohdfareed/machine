# Machine (mc)

Personal bootstrap and dotfile manager for Apple Silicon macOS, Windows and
Ubuntu WSL2. Linux containers do not imply support for a Linux host.

## Scope and access

- **Homelab** requires owner review of the repository changes and explicit
  deployment approval before SSH, deployment or any live change. Review
  source without contacting the host. Report a missing submodule before host work.
- Keep this public checkout free of credentials, histories and generated state.
  Never print secrets or read private keys into the app. Ordinary Git and SSH
  must work without 1Password. Gleason prohibits 1Password.
- Preserve staged and unstaged work, recovery copies and runtime data.
  Keep `archive/` untouched and outside checks and fixes. Keep data transfers
  and one-time repairs separate from routine deployment.

## Before changing a subsystem

Read the applicable guides even when starting at the repository root. For
changes to both declarations and their interpretation, use both guides.

| Work | Guide |
| --- | --- |
| CLI, resolution, runtime, deployment or app tests | `app/AGENTS.md` |
| Manifests, modules, packages, files or setup | `config/AGENTS.md` |
| Shell profiles, terminal startup or completions | `config/modules/shell/AGENTS.md` as well |
| Homelab, including local review | `config/modules/homelab/AGENTS.md` in the separate repository |

For deployment, upgrade or sync with `mc`, use
`.agents/skills/machine-deployment/SKILL.md`.
For a mismatch between a declaration and a running machine, use
`.agents/skills/machine-troubleshooting/SKILL.md`. The homelab guide points
to its own skills, which may be invisible from the parent checkout.

## Verify the change

- Run `./scripts/check.py` on Unix or `uv run --no-sync python scripts/check.py`
  on Windows. Keep checks independent of the saved machine, installed package
  managers and Full Disk Access. Use `uv run mc --help` for the checkout's CLI.
- Reserve `./scripts/fix.py` (`uv run python scripts/fix.py` on Windows) for
  requested pre-commit preparation. It upgrades dependencies and rewrites files.
- Limit permanent tests to `app/` business logic. Use disposable fixtures for
  manifests, setup and bootstrap. Check Windows path and script behavior when
  relevant. Report what actually ran and what remains unverified.
- For installation changes, check both a fresh install and an upgrade with
  existing files and settings to preserve.
- Review both staged and unstaged diffs, including changes inside submodules.
  Check the affected workflow. A valid declaration doesn't prove deployment.

## Maintain the repository

- Keep orchestration in `app/`. Standalone services own their dependencies,
  tests and docs. Keep Compose Dependabot coverage in this repository.
- Prefer shared tool configuration over editor-specific rules. Put spelling
  exceptions in `pyproject.toml` under `tool.typos`.
- Put public interfaces first and prefix private helpers with `_`. Preserve
  meaningful step comments and the existing 79-column `MARK:` sections.
- Update owner docs on request or when behavior changes. Preserve owner-written
  commands, tables, diagrams and structure unless asked to reorganize them.
  Verify examples against the actual command, including defaults and side
  effects. Use Mermaid for diagrams.
- Add guidance only where it changes a future decision. Keep local exceptions
  in the nearest guide and repeatable procedures in skills. Leave implementation
  details in code and one-off requests in the conversation. Keep agent rules
  out of owner documentation.
