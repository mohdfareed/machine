"""Native Tailscale client for personal machines."""

from app.config.models import Module, Package, Platform

module = Module(
    platforms=[Platform.MAC, Platform.WIN],
    packages=[
        Package(name="tailscale", cask="tailscale", winget="Tailscale.Tailscale"),
    ],
)
