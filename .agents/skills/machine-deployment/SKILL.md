---
name: machine-deployment
description: Preview, apply or verify mc deploy, upgrade or sync on a machine. For Ubuntu services follow the homelab deployment skill.
---

# Operate mc

Compare `mc show home` and `mc show id` with the intended checkout and
machine. Confirm the native platform. A preview or source edit doesn't
authorize applying changes. For the homelab, follow the review and approval
rules in `config/modules/homelab/AGENTS.md` before host work.

## Choose the scope

- **Deploy.** Inspect `mc show -m ID` and preview `mc deploy -m ID -n`.
  Previews list even installed packages. Appending module names includes
  their prerequisites and overrides but skips machine-only files, packages
  and scripts. Applying even a filtered deploy saves the machine ID and
  rewrites `env.mc.ps1` before setup completes.
- **Upgrade.** Preview `mc upgrade -n` against the saved machine. Module names
  limit custom maintenance only. If the request covers just one package,
  don't use this command to upgrade everything managed on the host.
- **Sync.** Preview `mc sync -n`. Check branch, staged and unstaged edits,
  and submodule status. Sync integrates canonical main into the current
  checkout and refreshes the installed CLI. It doesn't redeploy the machine.
  On conflict, preserve edits and stashes. Report the affected checkout and
  recovery state instead of forcing alignment.

Apply the reviewed operation without `-n` only within the requested scope.
Verify the affected links, versions or command resolution in the intended
host environment. `mc validate -m ID` checks native declarations and sources,
so it cannot confirm installed managers or a completed deployment.
