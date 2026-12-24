param(
    [Parameter(Mandatory = $true)]
    [string]$InputFilePath,

    [Parameter(Mandatory = $true)]
    [string]$OutputFilePath
)

$InputPath = (Resolve-Path -LiteralPath $InputFilePath -ErrorAction Stop).ProviderPath

$OutputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath(
    $OutputFilePath
)

$outputDirectory = Split-Path -Parent $OutputPath

try {
    # Read the file and split the content into lines,
    # keeping the newline characters using a regex split that retains delimiters.
    # The pattern '(?<=\r?\n)' splits after each newline, keeping the newline as part of each line
    $rawContent = Get-Content -Path $InputPath -Raw
    $lines = $rawContent -split "(?<=\r?\n)"

    # Create an array to hold filtered lines
    $filteredLines = @()
    foreach ($line in $lines) {
        # Remove the newline characters for comparison
        $trimmedLine = $line.TrimEnd("`r", "`n")

        if ($trimmedLine -eq '*****') {
            Write-Host "Found '*****'. Stripping this line and all subsequent lines."
            break # Ignore all lines after '*****' separator
        }

        # Add the line to filtered lines (including its original newline characters)
        $filteredLines += $line
    }

    # Combine the filtered lines back into a single string and convert it to bytes using UTF8 encoding
    # Since each line already includes its newline, we simply join without adding additional separators
    $content = $filteredLines -join ''
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($content)

    # Create a SHA512 hash object
    $sha512 = [System.Security.Cryptography.SHA512]::Create()
    $hashBytes = $sha512.ComputeHash($bytes)

    # Write the hash bytes to the output file
    [System.IO.Directory]::CreateDirectory($outputDirectory) | Out-Null
    [System.IO.File]::WriteAllBytes($OutputPath, $hashBytes)
    Write-Host "SRS key successfully written to: $OutputPath"
}
catch {
    Write-Error "An error occurred: $_"
}
