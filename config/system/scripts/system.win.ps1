#!/usr/bin/env pwsh
$ErrorActionPreference = 'Stop'

$features = @(
    # remote desktop
    'Microsoft-RemoteDesktopConnection'
    # windows sandbox
    'Containers-DisposableClientVM'
)
& "$env:MC_SCRIPTS/enable_features.ps1" -Features $features
