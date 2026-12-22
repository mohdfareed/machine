#!/bin/sh
set -eu

# Register pwsh directly so applications recognize the login shell.
login_shell=$(command -v pwsh)
if ! grep -Fxq "$login_shell" /etc/shells; then
  echo "adding PowerShell to /etc/shells..."
  printf '%s\n' "$login_shell" | sudo tee -a /etc/shells
fi

# Read the account's login shell; $SHELL can be stale.
user=$(id -un)
if [ "$(uname)" = Darwin ]; then
  current_shell=$(dscl . -read "/Users/$user" UserShell)
  current_shell=${current_shell#*: }
else
  current_shell=$(getent passwd "$user")
  current_shell=${current_shell##*:}
fi

# Set PowerShell as the default shell.
if [ "$current_shell" != "$login_shell" ]; then
  echo "setting PowerShell as default shell..."
  chsh -s "$login_shell"
fi
