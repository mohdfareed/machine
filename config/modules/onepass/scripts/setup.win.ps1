#!/usr/bin/env pwsh
param([switch]$Admin)
$ErrorActionPreference = 'Stop'

# Release the Windows agent pipe only when 1Password is selected.
$agent = Get-Service -ErrorAction Stop | Where-Object Name -eq 'ssh-agent'
if (-not $agent -or ($agent.Status -eq 'Stopped' -and $agent.StartType -eq 'Disabled')) {
    return
}

if ($Admin) {
    $exitCode = 0
    try {
        Write-Host 'disabling the Windows OpenSSH authentication agent for 1Password...'
        if ($agent.StartType -ne 'Disabled') {
            Set-Service -Name ssh-agent -StartupType Disabled
        }
        if ($agent.Status -ne 'Stopped') {
            Stop-Service -Name ssh-agent
            (Get-Service -Name ssh-agent).WaitForStatus('Stopped', [TimeSpan]::FromSeconds(30))
        }
    }
    catch {
        Write-Error "Could not release the Windows SSH agent for 1Password: $_" -ErrorAction Continue
        $exitCode = 1
    }
    exit $exitCode
}

# Elevate only the service change; deployment keeps the invoking user's context.
& "$env:MC_SCRIPTS/elevate.ps1" -Script $PSCommandPath -Shell WindowsPowerShell
