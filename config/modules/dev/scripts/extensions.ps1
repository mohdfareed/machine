#!/usr/bin/env pwsh
$ErrorActionPreference = 'Stop'

# Install missing extensions.
$extensions = Get-Content -Raw "$PSScriptRoot/../vscode/extensions.json" | ConvertFrom-Json
foreach ($extension in $extensions) {
    code --install-extension $extension
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
