#!/usr/bin/env pwsh
param([switch]$Admin, [string]$Scripts = $env:MC_SCRIPTS)
$ErrorActionPreference = 'Stop'

# Pass the helper directory explicitly because UAC can change the environment.
if (!$Admin) {
    & "$Scripts/elevate.ps1" -Script $PSCommandPath -Shell WindowsPowerShell -Arguments @('-Scripts', $Scripts)
    return
}

& "$Scripts/install_capabilities.ps1" -Capabilities 'OpenSSH.Server~~~~0.0.1.0'

# Generate the default sshd_config on a fresh installation.
Get-Service -Name sshd | Set-Service -StartupType Automatic
Start-Service -Name sshd
