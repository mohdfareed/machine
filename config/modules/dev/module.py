"""Development runtimes, editors and desktop terminals."""

import os
from pathlib import Path

from app.config.models import FileMapping, Module, Package, Platform
from app.runtime.env import PLATFORM

from config.modules import shell

_vscode = Path("~") / "Library" / "Application Support" / "Code" / "User"
_zed = Path("~") / ".config" / "zed"
_local_app_data = Path("~") / "AppData" / "Local"

if PLATFORM == Platform.WIN:
    _local_app_data = Path(os.environ["LOCALAPPDATA"])
    _vscode = Path(os.environ["APPDATA"]) / "Code" / "User"
    _zed = Path(os.environ["APPDATA"]) / "Zed"

module = Module(
    depends=[shell],
    files=[
        # Terminals
        FileMapping(
            source="terminal/config.ghostty",
            target="~/.config/ghostty/config.ghostty",
            platforms=[Platform.MAC],
        ),
        FileMapping(
            source="terminal/win-term.json",
            target=_local_app_data
            / "Packages"
            / "Microsoft.WindowsTerminal_8wekyb3d8bbwe"
            / "LocalState"
            / "settings.json",
            platforms=[Platform.WIN],
        ),
        # VS Code
        FileMapping(
            source="vscode/snippets",
            target=_vscode / "snippets",
            platforms=[Platform.MAC, Platform.WIN],
        ),
        FileMapping(
            source="vscode/settings.json",
            target=_vscode / "settings.json",
            platforms=[Platform.MAC, Platform.WIN],
        ),
        FileMapping(
            source="vscode/keybindings.json",
            target=_vscode / "keybindings.json",
            platforms=[Platform.MAC, Platform.WIN],
        ),
        FileMapping(
            source="vscode/mcp.json",
            target=_vscode / "mcp.json",
            platforms=[Platform.MAC, Platform.WIN],
        ),
        # Zed
        FileMapping(
            source="zed/keymap.json",
            target=_zed / "keymap.json",
            platforms=[Platform.MAC, Platform.WIN],
        ),
        FileMapping(
            source="zed/settings.json",
            target=_zed / "settings.json",
            platforms=[Platform.MAC, Platform.WIN],
        ),
        FileMapping(
            source="zed/snippets.json",
            target=_zed / "snippets" / "snippets.json",
            platforms=[Platform.MAC, Platform.WIN],
        ),
        FileMapping(
            source="zed/tasks.json",
            target=_zed / "tasks.json",
            platforms=[Platform.MAC, Platform.WIN],
        ),
    ],
    packages=[
        # Development
        Package(name="python", brew="python", winget="Python.Python.3.14"),
        Package(brew="python-freethreading"),
        Package(name="go", brew="go", winget="golang.Go"),
        Package(name="dotnet", cask="dotnet-sdk", winget="Microsoft.DotNet.SDK.10"),
        # IDEs & Editors
        Package(
            name="vscode",
            cask="visual-studio-code",
            winget="microsoft.VisualStudioCode",
            platforms=[Platform.MAC, Platform.WIN],
        ),
        Package(
            cask="zed",
            winget="ZedIndustries.Zed",
            platforms=[Platform.MAC, Platform.WIN],
        ),
        Package(name="xcode", mas=497799835),
        # Terminals
        Package(name="ghostty", cask="ghostty", platforms=[Platform.MAC]),
        Package(
            name="windows-terminal",
            winget="microsoft.WindowsTerminal",
            platforms=[Platform.WIN],
        ),
        # Fonts
        Package(
            name="jetbrains-mono",
            cask="font-jetbrains-mono-nerd-font",
            winget="DEVCOM.JetBrainsMonoNerdFont",
        ),
        # Dependencies
        Package(
            brew="shellcheck",  # Zed bash extension
            winget="koalaman.shellcheck",
            platforms=[Platform.MAC, Platform.WIN],
        ),
    ],
)
