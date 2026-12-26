"""Personal laptop (macOS) machine manifest."""

from pathlib import Path

from app.config.models import Machine, Package
from config.modules import agents, dev, docker, onepass, tailscale

manifest = Machine(
    env={
        "MC_HOSTNAME": "mohd-macbook",
        "DEV": Path.home() / "Developer",
        "DEV_BIN": Path.home() / "Developer" / "bin",
        "ICLOUD": Path.home() / "Library" / "Mobile Documents" / "com~apple~CloudDocs",
        "GODOT": Path("/Applications/Godot_mono.app/Contents/MacOS/Godot"),
    },
    modules=[onepass, tailscale, agents, dev, docker],
    files=[],
    packages=[
        # Productivity
        Package(cask="craft"),
        Package(cask="windows-app"),  # win remote desktop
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
