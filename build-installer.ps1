<#
Builds Meditech Backup:
  dist\MeditechBackup.exe                            (one self-contained file)
  dist\installer\MeditechBackup-Setup-<version>.exe  (no admin needed; installs to C:\MeditechBackup)

  .\build-installer.ps1            # build the exe, then the installer
  .\build-installer.ps1 -NoBuild   # installer for dist\MeditechBackup.exe as it is

The version comes from <Version> in MeditechBackup\MeditechBackup.csproj. publish-update.ps1 runs this too.
Needs the .NET 9 SDK and Inno Setup 6 (winget install JRSoftware.InnoSetup).
#>
param([switch]$NoBuild)
$ErrorActionPreference = 'Stop'

$iscc = @(
    "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
    "$env:ProgramFiles\Inno Setup 6\ISCC.exe",
    "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) { throw "Inno Setup 6 isn't installed (winget install JRSoftware.InnoSetup)." }

$exe = Join-Path $PSScriptRoot 'dist\MeditechBackup.exe'
if (-not $NoBuild) {
    Push-Location (Join-Path $PSScriptRoot 'MeditechBackup')
    try { dotnet publish -c Release -o (Join-Path $PSScriptRoot 'dist') | Out-Host }
    finally { Pop-Location }
    if ($LASTEXITCODE -ne 0) { throw "dotnet publish failed (exit $LASTEXITCODE)" }
}
if (-not (Test-Path $exe)) { throw "No $exe. Run without -NoBuild." }

$version = ((Get-Item $exe).VersionInfo.ProductVersion -split '\+')[0]
if (-not $version) { throw "Can't read the version of $exe." }

& $iscc /Q "/DAppVersion=$version" "/DSourceExe=$exe" (Join-Path $PSScriptRoot 'installer\MeditechBackup.iss') | Out-Host
if ($LASTEXITCODE -ne 0) { throw "Inno Setup failed (exit $LASTEXITCODE)." }

$out = Join-Path $PSScriptRoot "dist\installer\MeditechBackup-Setup-$version.exe"
Write-Host "Built $out"
$out
