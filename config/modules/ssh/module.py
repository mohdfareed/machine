"""SSH server setup module."""

from app.config.models import FileMapping, Module, Platform

from config.modules import shell

module = Module(
    platforms=[Platform.MAC, Platform.WIN],
    depends=[shell],
    files=[FileMapping(source="authorized_keys", target="~/.ssh/authorized_keys", mode=0o600)],
)
