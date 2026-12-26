#!/usr/bin/env pwsh
param([switch]$Admin, [string]$Hostname)
$ErrorActionPreference = 'Stop'

if ($Admin) {
    # Enable dotfile links before file deployment.
    Write-Host 'enabling developer mode...'
    $path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock'
    New-Item -Path $path -Force | Out-Null
    New-ItemProperty -Path $path -Name AllowDevelopmentWithoutDevLicense `
        -PropertyType DWord -Value 1 -Force | Out-Null

    # set hostname
    if ($Hostname -and $env:COMPUTERNAME -ine $Hostname) {
        Write-Host "setting hostname..."
        Rename-Computer -NewName $Hostname -Force
    }

    return
}

# Allow the deployed PowerShell profile to load for the invoking user.
try {
    Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force
}
catch {
    # Allow overrides if the user has already set a more permissive policy.
    if ($_.FullyQualifiedErrorId -notlike 'ExecutionPolicyOverride,*' -or
        (Get-ExecutionPolicy -Scope CurrentUser) -ne 'RemoteSigned' -or
        (Get-ExecutionPolicy) -ne 'Bypass') {
        throw
    }
}

# Resolve the selected hostname before elevation.
$Hostname = $env:MC_ID
if ($env:MC_HOSTNAME) { $Hostname = $env:MC_HOSTNAME }
$arguments = @()
if ($Hostname) { $arguments += @('-Hostname', $Hostname) }

# Elevate only machine settings; pass public selections explicitly across UAC.
& "$env:MC_SCRIPTS/elevate.ps1" -Script $PSCommandPath -Arguments $arguments
