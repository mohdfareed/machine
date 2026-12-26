#!/usr/bin/env pwsh

# Prepare WSL for development and Docker Desktop without launching a distribution.
param([switch]$Admin, [switch]$InstallDistro, [string]$Scripts = $env:MC_SCRIPTS)
$ErrorActionPreference = 'Stop'

if (!$Admin) {
    # Distributions belong to the invoking user. Check them before elevation.
    try {
        $ErrorActionPreference = 'Continue'
        $distros = @(wsl.exe --list --quiet 2>$null | Where-Object { $_.Trim() })
        $install = $LASTEXITCODE -ne 0 -or !$distros.Count
    } finally {
        $ErrorActionPreference = 'Stop'
    }

    # Pass the helper directory explicitly across UAC.
    $options = @('-Scripts', $Scripts)
    if ($install) { $options += '-InstallDistro' }
    & "$Scripts/elevate.ps1" -Script $PSCommandPath -Shell WindowsPowerShell -Arguments $options
    return
}

if ($InstallDistro) {
    Write-Host 'installing WSL...'
    wsl.exe --install --no-launch
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

# A registered distribution can outlive a disabled Windows feature.
$features = @(
    'Microsoft-Windows-Subsystem-Linux'
    'VirtualMachinePlatform'
)
& "$Scripts/enable_features.ps1" -Features $features -All -Admin
