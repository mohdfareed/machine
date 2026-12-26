#!/usr/bin/env pwsh

<#
.SYNOPSIS
    Enable Windows optional features without restarting the host.
.PARAMETER Features
    Feature names to check in one Windows PowerShell session.
.PARAMETER All
    Enable required parent features as well.
.PARAMETER Admin
    Used internally when already running in elevated Windows PowerShell.
#>
param(
    [Parameter(Mandatory)][string[]]$Features,
    [switch]$All,
    [switch]$Admin
)
$ErrorActionPreference = 'Stop'

if (!$Admin) {
    # Windows PowerShell's -File accepts only a single string for an array argument.
    $options = @('-Features', ($Features -join ','))
    if ($All) { $options += '-All' }
    & "$PSScriptRoot/elevate.ps1" -Script $PSCommandPath -Shell WindowsPowerShell -Arguments $options
    return
}

# Check each feature independently so a pending reboot never triggers a second install.
$failed = [Collections.Generic.List[string]]::new()
foreach ($name in ($Features -split ',')) {
    try {
        $feature = Get-WindowsOptionalFeature -Online -FeatureName $name
        if ($feature.State -eq 'Enabled') { continue }
        if ($feature.State -eq 'EnablePending') {
            Write-Host "Restart Windows to finish enabling $name."
            continue
        }

        Write-Host "Enabling $name..."
        $result = Enable-WindowsOptionalFeature -Online -FeatureName $name -All:$All -NoRestart
        if ($result.RestartNeeded) { Write-Host "Restart Windows to finish enabling $name." }
    } catch {
        Write-Host "Failed to enable ${name}: $($_.Exception.Message)"
        $failed.Add($name)
    }
}
if ($failed.Count) { throw "Failed Windows features: $($failed -join ', ')" }
