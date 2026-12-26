#!/usr/bin/env pwsh
$ErrorActionPreference = 'Stop'

# Pass each configured extension to VS Code in the same invocation.
$extensions = Get-Content -Raw "$PSScriptRoot/../vscode/extensions.json" | ConvertFrom-Json
$arguments = foreach ($extension in $extensions) {
    '--install-extension', $extension
}

code @arguments --force
exit $LASTEXITCODE
