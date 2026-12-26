---
name: machine-deployment
description: Plan, preview, apply or verify mc deploy, upgrade or sync on a selected machine. For homelab operations use the submodule's deployment skill.
---

# Apply machine changes

## Establish scope

Read the root and relevant scoped AGENTS.md files. Identify the actual host,
native platform and requested change. Compare `mc show home` and `mc show id`
with the intended checkout and manifest. Resolve discrepancies before applying
anything. Do not infer authorization to deploy from an editing or preview request.

If the target is homelab, read `config/modules/homelab/AGENTS.md` and its
deployment skill. Stop before SSH or live changes until the owner has reviewed
the changes and explicitly approved deployment.

## Choose the operation

- **Deploy** uses `mc show -m ID` to inspect and `mc deploy -m ID -n` to preview.
  Append module names for a limited deploy. Dependencies and conventional overrides
  are included, machine-only files, packages and scripts require a full deploy.
  The preview lists even installed packages. Deployment saves the selection.
- **Upgrade** uses `mc upgrade -n` with the saved machine. Module filters limit
  custom maintenance only. Check the scope of manager-wide upgrades against
  the request before running them.
- **Sync** uses `mc sync -n`. Check staged and unstaged edits, branch and submodule
  status. Preserve local work. On a failed merge or stash restoration, stop and
  identify the recovery state. Never discard a stash or force submodule alignment.

## Apply and verify

Use `mc validate -m ID` for native configuration checks. It skips manager probes.
A missing manager can require setup during deploy. Distinguish this from
invalid declarations. A preview cannot establish live readiness.

Run the chosen operation without `-n` only within authorization. Stop on failure.
Verify affected targets, permissions, installed versions or CLI resolution against
the requested outcome. Report what changed, what remains manual and what was
only previewed.
