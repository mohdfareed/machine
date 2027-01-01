# Tailscale

## Connect a device

Deployment starts sign-in if needed. Complete the browser prompt and check
the device in [Machines](https://login.tailscale.com/admin/machines).
Windows setup enables unattended mode so access survives logout and reboot.

## Tailnet policy

Compare [tailscale.acl.jsonc](tailscale.acl.jsonc) with the live
[access controls](https://login.tailscale.com/admin/acls). Add each tailnet
member to the groups they need. Memberships combine.

- `group:files` allows SMB. File shares still require a login.
- `group:media` allows Plex, Scryer and Weaver.
- `group:apps` allows catalog downloads.
- `group:app-deployers`, tailnet admins and the owner can also deploy
  any listed app from the catalog.
- `group:exit-nodes` allows internet access through exit nodes.

The owner retains full access. Apply the reviewed policy in the admin
console. Deploying the client does not update the tailnet policy.

## Publish a Service

1. For HTTPS, enable MagicDNS and HTTPS certificates under
   [DNS](https://login.tailscale.com/admin/dns).
2. Create the [Service](https://tailscale.com/docs/features/tailscale-services)
   in the admin console with the name, endpoint and tags defined by the app.
3. Start the tagged host that advertises it. Check the Service's hosts and
   approve the expected host if its advertisement is pending.

The sample policy automatically approves hosts with `tag:homelab` for
Services with that tag. Client access still depends on the grants.
