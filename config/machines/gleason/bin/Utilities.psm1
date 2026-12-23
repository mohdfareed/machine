function Find-Item {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Filter,
        [string]$Path = ".",
        [switch]$FullNames = $false,
        [switch]$NonRecursive = $false
    )

    if ($NonRecursive) {
        $items = Get-ChildItem -Path $Path -Filter $Filter
    }
    else {
        $items = Get-ChildItem -Path $Path -Filter $Filter -Recurse
    }

    if ($FullNames) {
        $items | Select-Object -ExpandProperty FullName
    }
    else {
        $items
    }
}

function Get-ChildItemWithSize {
    param(
        [string]$Path = ".",
        [switch]$Recurse = $false
    )

    # Pass the parameters to Get-ChildItem
    $items = Get-ChildItem -Path $Path -Recurse:$Recurse

    foreach ($item in $items) {
        if ($item.PSIsContainer) {
            # Calculate the size of the container
            $folderSize = Get-ChildItem -Path $item.FullName -Recurse -Force | 
            Where-Object { -not $_.PSIsContainer } | 
            Measure-Object -Property Length -Sum | 
            Select-Object -ExpandProperty Sum

            # Add a new property to store the size of the container
            $size = "{0:N2} MB" -f ($folderSize / 1MB)
        }
        else {
            $size = "{0:N2} MB" -f ($item.Length / 1MB)
        }

        # Create an output object that closely matches Get-ChildItem
        [PSCustomObject]@{
            Mode          = $item.Mode
            LastWriteTime = $item.LastWriteTime
            Size          = $size
            Name          = $item.Name
        }
    }
}
