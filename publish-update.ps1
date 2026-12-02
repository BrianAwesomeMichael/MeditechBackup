<#
Publishes a new version of Meditech Backup. The backup PC picks it up from GitHub within ~6 hours and installs it
between backup jobs (it closes itself, the installer puts the new exe in place and starts it again in the tray).

  .\publish-update.ps1                                   # next version (1.3.0 -> 1.3.1)
  .\publish-update.ps1 -Notes "Cleans up full drives"
  .\publish-update.ps1 -Version 1.4.0                    # a specific version number
  .\publish-update.ps1 -SetRollout paused                # stop offering the newest version (no build)

This bumps <Version> in MeditechBackup\MeditechBackup.csproj, builds the exe (with the read-only GitHub token
built in, see ..\MeditechUpdater\README.md) and the installer, then signs and publishes it with
..\MeditechUpdater\publish.ps1. Copy server\backupService\ to 201 too if status.js/.css or the PHP changed.
To undo a bad version, publish a newer version number built from the good code.
#>
[CmdletBinding(DefaultParameterSetName = 'Build')]
param(
    [Parameter(ParameterSetName = 'Build')][string]$Version,
    [Parameter(ParameterSetName = 'Build')][string]$Notes = "",
    [string]$Pilot,
    [Parameter(ParameterSetName = 'Rollout', Mandatory = $true)][ValidateSet('all', 'pilot', 'paused')][string]$SetRollout,
    [string]$KeyFile
)
$ErrorActionPreference = 'Stop'
$publish = Join-Path $PSScriptRoot '..\MeditechUpdater\publish.ps1'
if (-not (Test-Path $publish)) { throw "Needs MeditechUpdater next to this folder ($publish)." }
$extra = @{}
if ($KeyFile) { $extra.KeyFile = $KeyFile }

if ($PSCmdlet.ParameterSetName -eq 'Rollout') { & $publish -App MeditechBackup -SetRollout $SetRollout -Pilot $Pilot; return }

$csproj = Join-Path $PSScriptRoot 'MeditechBackup\MeditechBackup.csproj'
$xml = [IO.File]::ReadAllText($csproj)
$current = [version]([regex]::Match($xml, '<Version>([^<]+)</Version>').Groups[1].Value)
$published = & $publish -App MeditechBackup -Published
if ($published) { $published = [version]$published }

if ($Version) { $new = [version]$Version }
else {
    $base = $current
    if ($published -and $published -gt $base) { $base = $published }
    $new = New-Object version $base.Major, $base.Minor, ($base.Build + 1)
}
if ($published -and $new -le $published) { throw "Version $new isn't newer than the published $published." }
Write-Host "Building MeditechBackup $new (csproj was $current; published: $(if ($published) { $published } else { 'none' }))"

$xml = [regex]::Replace($xml, '<Version>[^<]+</Version>', "<Version>$($new.ToString(3))</Version>")
[IO.File]::WriteAllText($csproj, $xml, (New-Object System.Text.UTF8Encoding $false))

$env:MeditechRequireToken = 'true'   # the build fails without the GitHub token (it could never update itself)
$setup = & (Join-Path $PSScriptRoot 'build-installer.ps1') | Select-Object -Last 1
& $publish -App MeditechBackup -Installer $setup -Version $new.ToString(3) -Notes $Notes -Pilot $Pilot @extra
