# Launch Aliens: Eradication TC with Freedoom Phase 2.
[CmdletBinding()]
param(
    [ValidateSet('eradication', 'freedoom2', 'oatb', 'd2twid', 'doomedinspace')]
    [string]$MapPack = 'eradication',
    [switch]$DarkDoomZ
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

$install = Get-GzdSavedInstall
$exe = Get-GzdEngineExe $install
if (-not $exe) {
    throw "GZDoom is not installed at $install. Run windows\setup.ps1."
}
$extras = @()
if ($DarkDoomZ) { $extras += 'darkdoomz' }
$launchArgs = Get-GzdLaunchArgs -GameDir $install -Mode aliens -MapPack $MapPack -Extras $extras
$quoted = foreach ($item in $launchArgs) {
    if ($item -match '\s') { '"' + $item + '"' } else { $item }
}
Write-GzdLog "Starting Aliens: Eradication ($MapPack)"
Start-Process -FilePath $exe -WorkingDirectory $install -ArgumentList ($quoted -join ' ') | Out-Null
