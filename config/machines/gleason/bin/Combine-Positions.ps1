param(
    [string]$MachinePositionsPath,
    [string]$PartPositionsPath,
    [string]$OutputPath = "combined-positions.csv"
)

$ErrorActionPreference = "Stop"

function Read-JsonLines {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    Get-Content -LiteralPath $Path | Where-Object { $_.Trim() } | ForEach-Object {
        $_ | ConvertFrom-Json
    }
}

if ($MachinePositionsPath) {
    $machineFile = Get-Item -LiteralPath $MachinePositionsPath
}
else {
    $machineFile = Get-ChildItem -LiteralPath . -File -Filter "*machine*positions*.jsonl" | Select-Object -First 1
}

if ($PartPositionsPath) {
    $partFile = Get-Item -LiteralPath $PartPositionsPath
}
else {
    $partFile = Get-ChildItem -LiteralPath . -File -Filter "*part*positions*.jsonl" | Select-Object -First 1
}

if (-not $machineFile) {
    throw "Could not find a machine positions JSONL file in the current directory."
}

if (-not $partFile) {
    throw "Could not find a part positions JSONL file in the current directory."
}

$machineRecords = @(Read-JsonLines -Path $machineFile.FullName)
$partRecords = @(Read-JsonLines -Path $partFile.FullName)

if ($machineRecords.Count -eq 0) {
    throw "Machine positions file is empty: $($machineFile.FullName)"
}

if ($partRecords.Count -eq 0) {
    throw "Part positions file is empty: $($partFile.FullName)"
}

$axisNames = @(
    $machineRecords[0].Positions.PSObject.Properties.Name
    $partRecords[0].Positions.PSObject.Properties.Name
) | Select-Object -Unique

$rows = foreach ($machineRecord in $machineRecords) {
    $nearestPartRecord = $partRecords |
        Sort-Object { [Math]::Abs([double]$_.ElapsedMs - [double]$machineRecord.ElapsedMs) } |
        Select-Object -First 1

    $row = [ordered]@{
        timestamp = $machineRecord.TimestampUtc.ToUniversalTime().ToString("o")
    }

    foreach ($axisName in $axisNames) {
        $row["$axisName machine"] = $machineRecord.Positions.$axisName
        $row["$axisName part"] = $nearestPartRecord.Positions.$axisName
    }

    [pscustomobject]$row
}

$resolvedOutputPath = if ([System.IO.Path]::IsPathRooted($OutputPath)) {
    $OutputPath
}
else {
    Join-Path -Path (Get-Location) -ChildPath $OutputPath
}

$rows | Export-Csv -LiteralPath $resolvedOutputPath -NoTypeInformation -Encoding utf8

Write-Host "Wrote $($rows.Count) rows to $resolvedOutputPath"
