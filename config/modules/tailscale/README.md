# Tailscale

## Connect a device

Deployment starts sign-in if needed. Complete the browser prompt and check
the device in [Machines](https://login.tailscale.com/admin/machines).
Windows setup enables unattended mode so access survives logout and reboot.

## Tailnet policy

1. Compare [tailscale.acl.jsonc](tailscale.acl.jsonc) with the live
   [access controls](https://login.tailscale.com/admin/acls). Check family
   membership, shared-device access and existing rules before saving changes.
2. Define tags in `tagOwners` before assigning them to devices, auth keys or
   Services. Review `grants` for who can connect and on which ports.
3. Apply the reviewed policy in the admin console. Deploying the client
   does not update the tailnet policy.

The sample grants family members HTTPS access to `tag:media` and permits
exit-node use. Devices with `tag:chatgpt` can reach **each other** on TCP
22 and 443. Only use that tag where both directions are intended.

## Publish a Service

1. For HTTPS, enable MagicDNS and HTTPS certificates under
   [DNS](https://login.tailscale.com/admin/dns).
2. Create the [Service](https://tailscale.com/docs/features/tailscale-services)
   in the admin console with the name, endpoint and tags defined by the app.
3. Start the tagged host that advertises it. Check the Service's hosts and
   approve the expected host if its advertisement is pending.

The sample policy automatically approves hosts with `tag:homelab` for
Services with that tag. Client access still depends on the grants.
