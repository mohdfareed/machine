"""Agents module to set up ChatGPT, Claude, and other AI agents."""

from app.config.models import FileMapping, Module, Package, Platform

module = Module(
    platforms=[Platform.MAC, Platform.WIN],
    files=[
        FileMapping(source="instructions.md", target="~/.codex/AGENTS.md"),
        FileMapping(source="instructions.md", target="~/.claude/CLAUDE.md"),
        FileMapping(source="instructions.md", target="~/.copilot/copilot-instructions.md"),
    ],
    packages=[
        # OpenAI
        Package(name="chatgpt", cask="chatgpt", winget="9PLM9XGG6VKS"),
        Package(name="codex", cask="codex", winget="OpenAI.Codex"),
        # Anthropic
        Package(name="claude", cask="claude", winget="Anthropic.Claude"),
        Package(name="claude-code", cask="claude-code", winget="Anthropic.ClaudeCode"),
        # GitHub
        Package(name="copilot", cask="github-copilot-app", winget="GitHub.CopilotApp"),
        Package(name="copilot-cli", cask="copilot-cli", winget="GitHub.Copilot"),
    ],
)
