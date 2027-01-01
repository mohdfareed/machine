#!/usr/bin/env pwsh
$ErrorActionPreference = 'Stop'

# Use the interactive shell even when setup starts in Windows PowerShell.
if ($PSVersionTable.PSVersion.Major -lt 7) {
    & pwsh -NoProfile -File $PSCommandPath
    exit $LASTEXITCODE
}

# Install mc completion.
Write-Output "Installing mc completion..."
$ConfigHome = Split-Path -Parent $PROFILE.CurrentUserAllHosts
New-Item -ItemType Directory -Force "$ConfigHome/completions" | Out-Null
mc --show-completion > "$ConfigHome/completions/mc.ps1"

# Add Carapace bridge to brew zsh completion.
if (-not $IsWindows) {
    Write-Output "Setting up Carapace bridge..."
    $bridgeDir = Join-Path $HOME '.config/carapace/bridge/zsh'
    New-Item -ItemType Directory -Path $bridgeDir -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $bridgeDir '.zshrc') -Encoding utf8 `
        -Value 'fpath=("${HOMEBREW_PREFIX:?}/share/zsh/site-functions" $fpath)'
}

# Sign in to GitHub.
Write-Output "Signing in to GitHub..."
gh auth status --active --hostname github.com *> $null
if ($LASTEXITCODE -ne 0) {
    gh auth login --hostname github.com --web --git-protocol https --scopes workflow
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
gh config set git_protocol https --host github.com
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

# Install interactive modules.

Write-Output "Installing interactive shell modules..."
Install-Module -Name PSFzf -Scope CurrentUser -Repository PSGallery -Force

# Parameter descriptions are optional when help downloads are unavailable.
Write-Output "Installing PowerShell help..."
$helpModules = @(
    'Microsoft.PowerShell.Core'
    'Microsoft.PowerShell.Management'
    'Microsoft.PowerShell.Utility'
)
Update-Help -Scope CurrentUser -Module $helpModules -UICulture en-US -ErrorAction Continue

# Populate the offline example cache.
if (Get-Command tldr -CommandType Application -ErrorAction Ignore) {
    tldr --update
}
