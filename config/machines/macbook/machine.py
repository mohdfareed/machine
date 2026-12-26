"""Personal laptop (macOS) machine manifest."""

from pathlib import Path

from app.config.models import Machine, Package
from config.modules import agents, dev, docker, homelab, onepass, tailscale

manifest = Machine(
    env={
        "MC_HOSTNAME": "mohd-macbook",
        "DEV": Path.home() / "Developer",
        "DEV_BIN": Path.home() / "Developer" / "bin",
        "ICLOUD": Path.home() / "Library" / "Mobile Documents" / "com~apple~CloudDocs",
        "GODOT": Path("/Applications/Godot_mono.app/Contents/MacOS/Godot"),
    },
    # TODO: Add and test PC outage recovery under config/machines/macbook/homelab/
    # using the shared Ubuntu server setup and a Restic restore.
    modules=[onepass, tailscale, agents, dev, docker, homelab],
    files=[],
    packages=[
        Package(cask="windows-app"),  # win remote desktop
        # Productivity
        Package(cask="craft"),
        Package(name="keynote", mas=361285480),
        Package(name="numbers", mas=361304891),
        Package(name="pages", mas=361309726),
        # Design
        Package(cask="figma"),
        Package(cask="sf-symbols"),
        Package(cask="font-computer-modern"),
        # Media
        Package(cask="spotify"),  # music player
        Package(name="infuse", mas=1136220934),  # media player
    ],
)
