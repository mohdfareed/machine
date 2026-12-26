"""Gleason work machine manifest."""

from pathlib import Path

from app.config.models import Machine, Package
from config.modules import agents, dev

manifest = Machine(
    env={
        "DEV": Path.home() / "Dev",
        "DEV_BIN": Path.home() / "Dev" / "bin",
        "GEMS_DEV": Path.home() / "Dev" / "GEMS",
        "MC_HOSTNAME": "mfareedrmt1",
    },
    modules=[dev, agents],
    packages=[
        Package(name="vs-professional", winget="microsoft.visualstudio.professional"),
        Package(name="craft-docs", winget="LukiLabs.Craft"),
    ],
)
