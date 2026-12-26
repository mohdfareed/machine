"""Homelab manifest for Windows and WSL."""

from pathlib import Path

from app.config.models import Machine, Package, Platform
from config.modules import agents, dev, docker, homelab, onepass, ssh, tailscale

sib_script_install_path = '$env:STEAM_INPUT_BRIDGE_REPO = "$env:DEV\\steam-input-bridge"'
sib_script_url = (
    "https://raw.githubusercontent.com/mohdfareed/steam-input-bridge/main/Scripts/Bootstrap-App.ps1"
)

manifest = Machine(
    env={
        "DEV": Path.home() / "Development",
        "ICLOUD": Path.home() / "iCloudDrive",
    },
    modules=[onepass, docker, homelab, ssh, tailscale, agents, dev],
    packages=[
        # Development
        Package(name="visual-studio", winget="Microsoft.VisualStudio.Community"),
        # System
        Package(name="cpu-z", winget="CPUID.CPU-Z"),
        Package(name="rufus", winget="Rufus.Rufus"),
        # Utilities
        Package(name="icloud", winget="9PKTQ5699M62"),
        Package(name="craft", winget="LukiLabs.Craft"),
        Package(name="discord", winget="Discord.Discord"),
        # FIXME: Spotify installer fails with winget error: -1978335212
        # Installer failed with exit code: 29
        # Spotify Installer - A Windows Store install of Spotify is already on the system.
        # Package(name="spotify", winget="Spotify.Spotify"),
        # ─────────────────────────────────────────────────────────────────────
        # Gaming
        # ─────────────────────────────────────────────────────────────────────
        Package(name="steam", winget="valve.Steam"),
        # Clients
        Package(name="riot", winget="RiotGames.Valorant.NA"),
        Package(name="blizard", winget="Blizzard.BattleNet"),
        Package(name="epic", winget="EpicGames.EpicGamesLauncher"),
        # Peripherals
        Package(name="8bit-do", winget="8BitDo.UltimateSoftwareV2"),
        Package(name="razer", winget="RazerInc.RazerInstaller.Synapse4"),
        # Steam Utilities
        Package(name="steam-rom-manager", winget="SteamGridDB.RomManager"),
        Package(
            name="steam-input-bridge",
            platforms=[Platform.WIN],
            cmd=f"{sib_script_install_path}; irm {sib_script_url} | iex",
        ),
    ],
)
