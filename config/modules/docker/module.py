"""Docker Desktop for development on selected hosts."""

from app.config.models import Module, Package, Platform

module = Module(
    platforms=[Platform.MAC, Platform.WIN],
    packages=[Package(cask="docker-desktop", platforms=[Platform.MAC])],
)
