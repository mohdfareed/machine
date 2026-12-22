"""Agents module to set up ChatGPT, Claude, and other AI agents."""

from app.config.models import Module, Package

module = Module(
    packages=[
        Package(name="chatgpt", cask="chatgpt", winget="9PLM9XGG6VKS"),
        Package(name="codex", cask="codex", winget="OpenAI.Codex"),
        Package(name="claude", cask="claude", winget="Anthropic.Claude"),
        Package(name="claude-code", cask="claude-code", winget="Anthropic.ClaudeCode"),
    ],
)
