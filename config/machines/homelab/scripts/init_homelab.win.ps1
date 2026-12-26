#!/usr/bin/env pwsh
$ErrorActionPreference = 'Stop'

# Only a full deployment of this machine should provision the server VM.
& "$env:MC_HOME/config/modules/homelab/scripts/_vm.win.ps1" @args
