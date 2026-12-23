[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Key,

    [Parameter(Mandatory = $true)]
    [string]$Culture,

    [Parameter(Mandatory = $true)]
    [string]$Text
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# Configuration
$ApiBaseUrl = "https://us-gwr-docker1:8401/api/v2"
$RequestTimeoutSeconds = 30
$SkipCertificateCheck = $true
$AllowInsecureRedirect = $true
$DefaultHeaders = @{}

# MARK: Functions
# ============================================================================

function Get-JsonErrorMessage {
    param(
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.ErrorRecord]$ErrorRecord
    )

    if ($ErrorRecord.ErrorDetails -and -not [string]::IsNullOrWhiteSpace($ErrorRecord.ErrorDetails.Message)) {
        return $ErrorRecord.ErrorDetails.Message
    }

    $exception = $ErrorRecord.Exception
    $response = $null

    if ($exception.PSObject.Properties.Name -contains 'Response') {
        $response = $exception.Response
    }

    if (-not $response) {
        return $exception.Message
    }

    try {
        $stream = $response.GetResponseStream()
        if (-not $stream) {
            return $exception.Message
        }

        $reader = [System.IO.StreamReader]::new($stream)
        $body = $reader.ReadToEnd()
        if ([string]::IsNullOrWhiteSpace($body)) {
            return $exception.Message
        }

        try {
            $json = $body | ConvertFrom-Json
            if ($json.Message) {
                if ($json.Message -is [System.Array]) {
                    return ($json.Message -join '; ')
                }

                return [string]$json.Message
            }

            if ($json.title) {
                return [string]$json.title
            }
        }
        catch {
            return $body
        }

        return $body
    }
    catch {
        return $exception.Message
    }
}

function Invoke-Api {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet("GET", "POST", "PUT")]
        [string]$Method,

        [Parameter(Mandatory = $true)]
        [string]$Path,

        [object]$Body
    )

    $uri = "{0}/{1}" -f $script:ApiBaseUrl.TrimEnd("/"), $Path.TrimStart("/")
    $invokeParams = @{
        Method      = $Method
        Uri         = $uri
        Headers     = $script:DefaultHeaders
        TimeoutSec  = $script:RequestTimeoutSeconds
        ContentType = "application/json"
    }

    if ($PSVersionTable.PSVersion.Major -ge 7) {
        if ($script:SkipCertificateCheck) {
            $invokeParams.SkipCertificateCheck = $true
        }

        if ($script:AllowInsecureRedirect) {
            $invokeParams.AllowInsecureRedirect = $true
        }
    }

    if ($PSBoundParameters.ContainsKey("Body")) {
        $invokeParams.Body = ($Body | ConvertTo-Json -Depth 10)
    }

    try {
        return Invoke-RestMethod @invokeParams
    }
    catch {
        $message = Get-JsonErrorMessage -ErrorRecord $_
        throw "API request failed: $Method $uri`n$message"
    }
}

function Confirm-Overwrite {
    param(
        [Parameter(Mandatory = $true)]
        [string]$KeyName,

        [Parameter(Mandatory = $true)]
        [string]$CultureCode,

        [Parameter(Mandatory = $true)]
        [string]$ExistingText,

        [Parameter(Mandatory = $true)]
        [string]$NewText
    )

    Write-Host "An existing translation was found for key '$KeyName' and culture '$CultureCode'."
    Write-Host "Existing: $ExistingText"
    Write-Host "New     : $NewText"

    while ($true) {
        $answer = Read-Host "Overwrite existing translation? [y/N]"
        if ([string]::IsNullOrWhiteSpace($answer)) {
            return $false
        }

        switch ($answer.Trim().ToLowerInvariant()) {
            "y" { return $true }
            "yes" { return $true }
            "n" { return $false }
            "no" { return $false }
            default { Write-Host "Please enter 'y' or 'n'." }
        }
    }
}

# MARK: Main
# ============================================================================

# Get the latest phrase ID for the key
$encodedKey = [System.Uri]::EscapeDataString($Key)
$keyResponse = Invoke-Api -Method GET -Path "keys/name/$encodedKey"
if (-not $keyResponse.latestPhraseID) {
    throw "Key '$Key' did not return a latestPhraseID."
}

# Get the phrase for the latest phrase ID
$phraseId = [int]$keyResponse.latestPhraseID
$phraseResponse = Invoke-Api -Method GET -Path "phrases/id/$phraseId"
$existingTranslation = $null
if ($phraseResponse.translations) {
    $existingTranslation = $phraseResponse.translations |
        Where-Object { $_.cultureCode -eq $Culture } |
        Select-Object -First 1
}

# Create a new translation and exit if none already exist
if ($null -eq $existingTranslation) {
    $createBody = @{
        phraseID    = $phraseId
        cultureCode = $Culture
        text        = $Text
    }

    $created = Invoke-Api -Method POST -Path "translations" -Body $createBody
    Write-Host "Created translation ID $($created.id) for key '$Key' and culture '$Culture'."
    exit 0
}

$shouldOverwrite = Confirm-Overwrite `
    -KeyName $Key `
    -CultureCode $Culture `
    -ExistingText ([string]$existingTranslation.text) `
    -NewText $Text

# Prompt the user to confirm overwriting the existing translation
if (-not $shouldOverwrite) {
    Write-Host "Update cancelled. No changes made."
    exit 0
}

$updateBody = @{
    text = $Text
}

# Update the existing translation
$updated = Invoke-Api -Method PUT -Path "translations/id/$($existingTranslation.id)" -Body $updateBody
Write-Host "Updated translation ID $($updated.id) for key '$Key' and culture '$Culture'."
