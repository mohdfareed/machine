# Homelab

| Name             | Role                                                             |
| ---------------- | ---------------------------------------------------------------- |
| `homelab`        | Windows 11 Pro, games, WSL and Docker Desktop                    |
| `homelab-server` | Ubuntu Server LTS in Hyper-V, Docker Engine and private services |
| `files`          | SMB over Tailscale                                               |

## BIOS

On the ASUS TUF Gaming B850M-PLUS WIFI

1. Enable **SVM Mode** if virtualization is disabled.
2. Set **Advanced → APM Configuration → Restore AC Power Loss** to **Power On**.

Keep the Ryzen 5 9600X at stock settings for unattended use. Leave normal
boost enabled and skip manual overclocking, undervolting and PBO tuning.

## Windows host

The full deployment runs this machine's [VM setup](scripts/init_homelab.win.ps1)
and [AC power settings](scripts/system.win.ps1). Its
[SSH configuration](ssh/homelab-server-local) connects directly to Ubuntu.
Use `mc deploy homelab` to refresh just the management tools and their
prerequisites.

```powershell
mc validate -m homelab
mc deploy -m homelab -n
mc deploy -m homelab
```

1. Restart if Windows features or the computer name changed. Run
   `mc deploy -m homelab` again after the restart.
2. Follow the [Windows VM setup](../../modules/homelab/README.md).
3. Set Homepage's `TAILSCALE_HOMELAB_DEVICE_ID` to the Windows device ID.
