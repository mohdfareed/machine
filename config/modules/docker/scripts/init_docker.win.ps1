#!/usr/bin/env pwsh
param([switch]$Upgrade)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

# WinGet reports a different no-change result for each operation.
if ($Upgrade) {
    $operation = 'upgrade'
    $unchanged = 0x8A15002B  # No applicable upgrade.
} else {
    # System owns WSL setup. Docker needs the runtime even without a user distro.
    $missingWSL = 'Docker Desktop requires WSL. Run mc deploy system, restart Windows if needed, then retry.'
    if (!(Get-Command wsl.exe -ErrorAction SilentlyContinue)) { throw $missingWSL }
    $null | wsl.exe --status *> $null
    if ($LASTEXITCODE -ne 0) { throw $missingWSL }

    $features = @(
        'Microsoft-Hyper-V-All'
        'Containers'
    )
    & "$env:MC_SCRIPTS/enable_features.ps1" -Features $features -All

    $operation = 'install'
    $unchanged = 0x8A150061  # Already installed with --no-upgrade.
}

# Keep Windows containers available on both install and upgrade.
$wingetArguments = @(
    $operation
    '--id', 'Docker.DockerDesktop'
    '--exact', '--source', 'winget', '--scope', 'machine'
    '--accept-source-agreements', '--accept-package-agreements'
    '--override', 'install --quiet --accept-license --backend=wsl-2 --always-run-service'
)
if (!$Upgrade) { $wingetArguments += '--no-upgrade' }

winget @wingetArguments
if ($LASTEXITCODE -notin @(0, $unchanged)) {
    throw "Docker Desktop $operation failed (exit $LASTEXITCODE)"
}

# Keep bulk WinGet upgrades from bypassing the installer options.
winget pin add --id Docker.DockerDesktop --exact --source winget --force --accept-source-agreements
if ($LASTEXITCODE -ne 0) { throw "Could not pin Docker Desktop (exit $LASTEXITCODE)" }
