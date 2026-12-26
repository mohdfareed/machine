#!/usr/bin/env pwsh

# Load public variables prepared by deployment.
$ConfigHome = Split-Path -Parent $PROFILE.CurrentUserAllHosts
. (Join-Path $ConfigHome "env.mc.ps1")

# ═════════════════════════════════════════════════════════════════════════════
# MARK: Environment
# ═════════════════════════════════════════════════════════════════════════════

# Define environment variables.
$env:EDITOR = 'micro'
$env:VISUAL = 'zed --wait'
$env:PIP_REQUIRE_VIRTUALENV = $true
$env:GOPATH = Join-Path $HOME '.go'
$env:CLAUDE_CODE_PACKAGE_MANAGER_AUTO_UPDATE = 1

# Define binary paths.
$env:PATH += "$([IO.Path]::PathSeparator)/usr/local/bin/"         # system
$env:PATH += "$([IO.Path]::PathSeparator)$HOME/.local/bin"        # user
$env:PATH += "$([IO.Path]::PathSeparator)$HOME/.docker/bin"       # docker
$env:PATH += "$([IO.Path]::PathSeparator)$env:GOPATH/bin"         # go
$env:PATH += "$([IO.Path]::PathSeparator)/usr/local/share/dotnet" # dotnet sdk

# ═════════════════════════════════════════════════════════════════════════════
# MARK: Configuration
# ═════════════════════════════════════════════════════════════════════════════

# Activate Homebrew => ARM macOS and WSL (100ms).
foreach ($brew in @(
    '/opt/homebrew/bin/brew', '/home/linuxbrew/.linuxbrew/bin/brew'
)) {
    if (Test-Path $brew -PathType Leaf) {
        & $brew shellenv pwsh | Invoke-Expression
        break
    }
}
Remove-Variable brew -ErrorAction SilentlyContinue

# Load completions.
. (Join-Path $ConfigHome "completions/picker/setup.ps1")

# Initialize starship prompt (150ms).
Invoke-Expression (&starship init powershell)

# ═════════════════════════════════════════════════════════════════════════════
# MARK: Infrastructure
# ═════════════════════════════════════════════════════════════════════════════

# Load user aliases.
. (Join-Path $ConfigHome "aliases.ps1")

# Load machine-specific extras.
$mcProfile = Join-Path $ConfigHome "profile.mc.ps1"
if (Test-Path $mcProfile -PathType Leaf) {
    . $mcProfile
}
Remove-Variable configHome, mcProfile -ErrorAction SilentlyContinue
