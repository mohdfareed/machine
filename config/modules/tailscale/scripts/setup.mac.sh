#!/bin/sh
set -eu

# The app includes the CLI even when the optional PATH shortcut is missing.
client=/Applications/Tailscale.app/Contents/MacOS/Tailscale
if [ ! -x "$client" ]; then
    echo "Tailscale CLI not found" >&2
    exit 1
fi

if ! "$client" status >/dev/null 2>&1; then
    echo "Connecting to Tailscale..."
    sudo "$client" up
fi
