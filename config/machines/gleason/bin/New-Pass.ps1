# Examples:
# New-Pass -Password 'operator'

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][SecureString]$Password
)

$SaltSize = 16
$pass = ConvertFrom-SecureString $Password -AsPlainText
Write-Host "Generating hash for password: $pass"

$saltBytes = New-Object byte[] $SaltSize
[System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($saltBytes)
$salt = [Convert]::ToBase64String($saltBytes)

$salted = $pass + $salt
$bytes = [System.Text.Encoding]::UTF8.GetBytes($salted)
$sha256 = [System.Security.Cryptography.SHA256]::Create()
try {
    $hashBytes = $sha256.ComputeHash($bytes)
}
finally {
    $sha256.Dispose()
}

$hash = [Convert]::ToBase64String($hashBytes)
Write-Output "Hash: $hash"
Write-Output "Salt: $salt"
