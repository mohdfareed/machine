#!/usr/bin/env pwsh

# Install the Windows SSH client without enabling incoming connections.
param([switch]$Admin, [string]$Scripts = $env:MC_SCRIPTS)
$ErrorActionPreference = 'Stop'

# Check the Windows binaries directly so Git's bundled SSH cannot mask a
# missing client. Avoid elevation on machines that already have the tools.
$directory = Join-Path $env:SystemRoot 'System32\OpenSSH'
$tools = @(
    'ssh.exe'
    'scp.exe'
    'ssh-keygen.exe'
)
function _missingTools {
    $tools | Where-Object { !(Test-Path -LiteralPath (Join-Path $directory $_) -PathType Leaf) }
}
if (!(_missingTools)) { return }

# Pass the helper directory explicitly because UAC can change the environment.
if (!$Admin) {
    & "$Scripts/elevate.ps1" -Script $PSCommandPath -Shell WindowsPowerShell -Arguments @('-Scripts', $Scripts)
    return
}

& "$Scripts/install_capabilities.ps1" -Capabilities 'OpenSSH.Client~~~~0.0.1.0'

# Verify the binaries even when Windows reports the capability as installed.
$missing = _missingTools
if ($missing) {
    throw "Windows OpenSSH Client is missing tools in ${directory}: $($missing -join ', ')"
}
