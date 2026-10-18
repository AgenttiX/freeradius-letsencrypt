<#
.SYNOPSIS
    Test which key algorithms the TPM supports via the Microsoft Platform Crypto Provider.

.DESCRIPTION
    Creates ephemeral (non-persisted) keys for each algorithm and signs a test hash with them.
    Nothing is stored in the TPM or in the certificate stores.
    Use this to check whether a client can enroll TPM-backed certificates
    that are compatible with WPA3-Enterprise 192-bit mode,
    which requires ECDSA P-384 or RSA with at least 3072 bits.
    P-521 is tested for information only, as WPA3 192-bit mode does not use it.

.PARAMETER Provider
    The CNG key storage provider to test.

.EXAMPLE
    .\Test-TPM.ps1
#>
[CmdletBinding()]
param(
    [string]$Provider = "Microsoft Platform Crypto Provider"
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Security
$Cng = [System.Security.Cryptography.CngAlgorithm]

Write-Host "TPM information:"
tpmtool getdeviceinformation | Select-String -Pattern "TPM (Present|Version|Manufacturer Full Name|Vendor Id|Manufacturer Version|Spec Version)"
Write-Host

$Tests = @(
    @{ Name = "ECDSA_P256"; Algorithm = $Cng::ECDsaP256; Size = $null; Hash = "SHA256"; Wpa3192 = $false },
    @{ Name = "ECDSA_P384"; Algorithm = $Cng::ECDsaP384; Size = $null; Hash = "SHA384"; Wpa3192 = $true },
    @{ Name = "ECDSA_P521"; Algorithm = $Cng::ECDsaP521; Size = $null; Hash = "SHA512"; Wpa3192 = $false },
    @{ Name = "RSA 2048"; Algorithm = $Cng::Rsa; Size = 2048; Hash = "SHA256"; Wpa3192 = $false },
    @{ Name = "RSA 3072"; Algorithm = $Cng::Rsa; Size = 3072; Hash = "SHA384"; Wpa3192 = $true },
    @{ Name = "RSA 4096"; Algorithm = $Cng::Rsa; Size = 4096; Hash = "SHA384"; Wpa3192 = $true }
)

$Results = foreach ($Test in $Tests) {
    $Status = "OK"
    $Key = $null
    $Signer = $null
    try {
        $Params = New-Object System.Security.Cryptography.CngKeyCreationParameters
        $Params.Provider = New-Object System.Security.Cryptography.CngProvider($Provider)
        if ($Test.Size) {
            $Length = New-Object System.Security.Cryptography.CngProperty("Length", [BitConverter]::GetBytes([int]$Test.Size), "None")
            $Params.Parameters.Add($Length)
        }
        # A null key name creates an ephemeral key that is not persisted.
        $Key = [System.Security.Cryptography.CngKey]::Create($Test.Algorithm, $null, $Params)

        $HashAlgorithm = switch ($Test.Hash) {
            "SHA256" { [System.Security.Cryptography.SHA256]::Create() }
            "SHA384" { [System.Security.Cryptography.SHA384]::Create() }
            "SHA512" { [System.Security.Cryptography.SHA512]::Create() }
        }
        $Hash = $HashAlgorithm.ComputeHash([byte[]](1..64))
        $HashAlgorithm.Dispose()
        if ($Test.Algorithm -eq $Cng::Rsa) {
            $Signer = New-Object System.Security.Cryptography.RSACng($Key)
            $Name = New-Object System.Security.Cryptography.HashAlgorithmName($Test.Hash)
            $Padding = [System.Security.Cryptography.RSASignaturePadding]::Pkcs1
            $Signature = $Signer.SignHash($Hash, $Name, $Padding)
            $Valid = $Signer.VerifyHash($Hash, $Signature, $Name, $Padding)
        } else {
            $Signer = New-Object System.Security.Cryptography.ECDsaCng($Key)
            $Signature = $Signer.SignHash($Hash)
            $Valid = $Signer.VerifyHash($Hash, $Signature)
        }
        if (-not $Valid) {
            $Status = "Key created, but the $($Test.Hash) signature did not verify"
        }
    } catch {
        $Exception = $_.Exception
        while ($Exception.InnerException) { $Exception = $Exception.InnerException }
        $Status = "FAILED: $($Exception.Message.Trim())"
    } finally {
        if ($Signer) { $Signer.Dispose() }
        if ($Key) { $Key.Dispose() }
    }
    [pscustomobject]@{
        Algorithm = $Test.Name
        Hash = $Test.Hash
        Status = $Status
        "WPA3 192-bit" = if ($Test.Wpa3192) { "Yes" } else { "No" }
    }
}

Write-Host "Results for provider `"$Provider`":"
$Results | Format-Table -AutoSize

$Compatible = $Results | Where-Object { $_.Status -eq "OK" -and $_."WPA3 192-bit" -eq "Yes" }
if ($Compatible) {
    Write-Host "WPA3 192-bit compatible algorithms supported by this TPM: $($Compatible.Algorithm -join ', ')" -ForegroundColor Green
} else {
    Write-Host "This TPM does not support any algorithm compatible with WPA3 192-bit." -ForegroundColor Red
}
