#!/usr/bin/env pwsh
$ErrorActionPreference = 'Stop'

op signin | Out-Null
exit $LASTEXITCODE
