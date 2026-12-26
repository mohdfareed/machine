---
name: machine-troubleshooting
description: Trace a stale mc checkout, missing deployed file or tool, or a difference between shell, editor and SSH behavior on a configured machine.
---

# Locate the mismatch

For homelab work, follow `config/modules/homelab/AGENTS.md` before any host access.
Compare only the relevant values. Avoid environment dumps and secret-bearing logs.

1. **Checkout.** Compare `mc show home` with the repository being edited and
   `mc show id` with the intended manifest. These read the running installation
   and saved selection. An existing shell may still have older `MC_HOME` and
   `MC_ID` values.
2. **Selection.** Use `mc show -m ID` on the affected platform. Check module
   filters, prerequisites and machine overrides. A full manifest can include
   files and scripts omitted by the last filtered deployment.
3. **Target.** Resolve the actual link or executable in the failing process.
   Linked files follow checkout edits. Generated files such as `env.mc.ps1`
   need regeneration. Fix the declaration or generator and preserve local edits.
4. **Session.** Compare a fresh session with the original launch path, including
   profile loading and arguments. For editor and SSH issues, repeat the
   original probe through that application after an authorized fix.
