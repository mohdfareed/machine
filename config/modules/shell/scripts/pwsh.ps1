#!/usr/bin/env pwsh
$ErrorActionPreference = 'Stop'

# Use the interactive shell even when setup starts in Windows PowerShell.
if ($PSVersionTable.PSVersion.Major -lt 7) {
    & pwsh -NoProfile -File $PSCommandPath
    exit $LASTEXITCODE
}

# Install mc completion.
$ConfigHome = Split-Path -Parent $PROFILE.CurrentUserAllHosts
New-Item -ItemType Directory -Force "$ConfigHome/Completions" | Out-Null
mc --show-completion > "$ConfigHome/Completions/mc.ps1"

if (-not $IsWindows) {
    # Add Carapace bridge to brew zsh completion.
    $bridgeDir = Join-Path $HOME '.config/carapace/bridge/zsh'
    New-Item -ItemType Directory -Path $bridgeDir -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $bridgeDir '.zshrc') -Encoding utf8 `
        -Value 'fpath=("${HOMEBREW_PREFIX:?}/share/zsh/site-functions" $fpath)'
}

# Install interactive modules for the current user.
Install-Module -Name PSFzf -Scope CurrentUser -Repository PSGallery -Force
Install-Module -Name PSCompletions -Scope CurrentUser -Repository PSGallery -Force
psc config menu filter_mode subsequence
psc config menu show_mode inline-follow

# Sign in to GitHub.
gh auth status --active --hostname github.com *> $null
if ($LASTEXITCODE -ne 0) {
    gh auth login --web --git-protocol https --scopes workflow
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
