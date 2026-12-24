"""Native Tailscale client for personal machines."""

from app.config.models import Module, Package

module = Module(
    packages=[
        Package(name="tailscale", cask="tailscale", winget="Tailscale.Tailscale"),
    ],
)
