---
name: machine-troubleshooting
description: Diagnose drift between mc declarations and live machine behavior, including missing tools, stale dotfiles, shell startup and editor integration.
---

# Trace a machine discrepancy

1. Identify the failing host, application and launch mode. Record the smallest
   failing action. For homelab, read `config/machines/homelab/AGENTS.md` first.
   No SSH or live changes before owner review and explicit deployment approval.
2. Check `mc show home` and `mc show id` against the expected checkout and
   machine. Follow the declaration through its selected modules, dependencies,
   overrides and platform filters. Read the applicable AGENTS.md files.
3. Compare the resolved target with live state. Inspect only relevant link
   destinations, file modes, executable paths, versions or account settings.
   Never dump an environment or secret-bearing logs. Distinguish a stale process
   from a stale deployment.
4. Isolate one variable at a time. For shell problems, compare a clean session
   with the normal profile, account shell with terminal settings, and interactive
   input with the editor's actual command. Preserve quoting and argument order.
5. For an authorized fix, edit the source of truth. Prefer native settings.
   Avoid patching generated files, changing unrelated defaults or adding a
   permanent exception before reproducing the cause.
6. Repeat the failing action and check adjacent behavior. Distinguish a passing
   isolated command from a verified application session. Report evidence,
   remaining uncertainty and any required restart.
