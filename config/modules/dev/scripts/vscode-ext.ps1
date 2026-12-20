#!/usr/bin/env pwsh
$ErrorActionPreference = 'Stop'

# Install missing extensions.
$extensions = Get-Content -Raw "$PSScriptRoot/../vscode/extensions.json" | ConvertFrom-Json
$arguments = foreach ($extension in $extensions) {
    '--install-extension', $extension
}

# Execute command.
code @arguments --force
exit $LASTEXITCODE
