"""Baseline settings and utilities for full machine deployments."""

from app.config.models import Module, Package

module = Module(
    packages=[
        # NOTE: All packages must allow commercial use on platforms with commercial machines.
        # Utilities
        Package(brew="7zip", winget="7zip.7zip"),  # archiving
        # Windows
        Package(name="power-toys", winget="Microsoft.PowerToys"),
        Package(name="sys-internals", winget="Microsoft.Sysinternals.Suite"),
        Package(name="windows-advanced-settings", winget="9N8MHTPHNGVV"),
        Package(name="UniGetUI", winget="Devolutions.UniGetUI"),
        # macOS
        Package(brew="gnu-time"),  # benchmarking/profiling
        Package(name="wipr", mas=1662217862),  # ad blocker
        Package(name="unfold", mas=6760872758),  # quickLook plugin
        Package(cask="macpacker"),  # archives
        Package(cask="swish"),  # trackpad gestures
        Package(cask="vorssaint"),  # utilities
        Package(cask="iina"),  # local media player
    ],
)
