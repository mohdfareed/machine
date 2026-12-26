#!/usr/bin/env python3
"""Validate every machine on this platform without reading the saved selection."""

from app.config.discovery import list_machines
from app.config.loader import load_machine
from app.runtime.env import PLATFORM

for machine in list_machines():
    print(f"Validating {machine} ({PLATFORM})...", flush=True)
    load_machine(machine, validate=True)
