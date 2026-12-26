#!/usr/bin/env pwsh

<#
.SYNOPSIS
    Install missing capabilities in an elevated Windows PowerShell session.
.PARAMETER Capabilities
    Full Windows capability names. Stop before dependent setup if a reboot is needed.
#>
param([Parameter(Mandatory)][string[]]$Capabilities)
$ErrorActionPreference = 'Stop'

foreach ($name in $Capabilities) {
    $capability = Get-WindowsCapability -Online -Name $name
    if (!$capability) { throw "Unknown Windows capability: $name" }
    if ($capability.State -eq 'Installed') { continue }

    # A pending install must finish before callers can use its tools or services.
    if ($capability.State -ne 'InstallPending') {
        Write-Host "Installing $name..."
        $result = Add-WindowsCapability -Online -Name $name
        if (!$result.RestartNeeded) { continue }
    }
    throw "Restart Windows, then rerun mc deploy to finish installing $name."
}
