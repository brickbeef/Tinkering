# Open Urban Terror at its main menu (no auto-connect) so settings can be changed.
# Join the local bot server from Play -> Local, or with /connect 127.0.0.1:27960 in the console.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

$game = Get-UrTGameDir
if (-not (Test-UrTInstall $game)) {
    & (Join-Path $PSScriptRoot 'setup.ps1')
}
$clientHome = Get-UrTClientHome
New-Item -ItemType Directory -Force -Path (Join-Path $clientHome 'q3ut4') | Out-Null
$exe = Join-Path $game $script:UrTClientExe
Start-Process -FilePath $exe -WorkingDirectory $game -ArgumentList @('+set', 'fs_basepath', $game, '+set', 'fs_homepath', $clientHome) | Out-Null
