<#
.SYNOPSIS
    Installs DuckDuckGo for the account that started Atlas setup.
.DESCRIPTION
    The software phase starts this helper with Invoke-AtlasAsUser. WinGet
    registers the MSIX for that account, without changing its default browser.
.PARAMETER ExpectedUserSid
    The installing account recorded in the active install state.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$ExpectedUserSid
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. ([IO.Path]::Combine($PSScriptRoot, '..', 'Initialize-AtlasPowerShell.ps1'))

$account = [Security.Principal.WindowsIdentity]::GetCurrent().User
if (-not $account.IsAccountSid() -or $account.Value -cne $ExpectedUserSid) {
    throw 'DuckDuckGo installation requires the installing user.'
}

function Test-AtlasDuckDuckGoRegistration {
    $packages = @(Get-AppxPackage -Name 'DuckDuckGo.DesktopBrowser' -ErrorAction Stop)
    foreach ($package in $packages) {
        if ($package.PackageFamilyName -ceq 'DuckDuckGo.DesktopBrowser_ya2fgkz3nks94' -and
            $package.Status -eq 'Ok') {
            return $true
        }
    }
    return $false
}

if (Test-AtlasDuckDuckGoRegistration) { return }

# Reuse the picker's trusted WinGet resolver, source check and exit-code handling.
$manifest = Join-Path $PSScriptRoot '..\Modules\Atlas.Software\Atlas.Software.psd1'
$software = Import-Module -Name $manifest -PassThru -ErrorAction Stop
& $software {
    Invoke-AtlasSoftwarePickerPackageInstall -PackageId 'DuckDuckGo.DesktopBrowser' -Source winget
}
if (-not (Test-AtlasDuckDuckGoRegistration)) {
    throw 'WinGet finished without registering DuckDuckGo for the installing user.'
}
