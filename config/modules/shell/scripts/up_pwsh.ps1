#!/usr/bin/env pwsh
#Requires -Version 7.0
$ErrorActionPreference = 'Stop'

# Upgrade the interactive modules.
Update-Module -Name PSFzf -Force
Update-Help -ErrorAction Continue

# Refresh CLI examples outside interactive completion.
if (Get-Command tldr -CommandType Application -ErrorAction Ignore) {
    tldr --update
}
