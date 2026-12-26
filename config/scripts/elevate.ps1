#!/usr/bin/env pwsh

<#
.SYNOPSIS
    Relaunch a setup script with -Admin and stop the caller on failure.
.PARAMETER Script
    Pass the calling script's $PSCommandPath.
.PARAMETER Shell
    Keep the current interpreter, use Windows PowerShell for servicing,
    or require PowerShell 7 for scripts that depend on it.
.PARAMETER Arguments
    Additional public arguments, one array element per switch or value.
#>
param(
    [Parameter(Mandatory)][string]$Script,
    [ValidateSet('Current', 'WindowsPowerShell', 'pwsh')][string]$Shell = 'Current',
    [string[]]$Arguments = @()
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

$executable = switch ($Shell) {
    'Current' { (Get-Process -Id $PID).Path }
    'WindowsPowerShell' { Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe' }
    'pwsh' { 'pwsh' }
}

# Keep paths and values separate across UAC, including paths containing spaces.
$options = @('-NoProfile')
if ($Shell -ne 'pwsh') { $options += @('-ExecutionPolicy', 'Bypass') }
gsudo --direct $executable @options -File $Script -Admin @Arguments
if ($LASTEXITCODE) { throw "Elevation or setup failed for $Script (exit $LASTEXITCODE)." }
