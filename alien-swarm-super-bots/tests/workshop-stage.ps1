# Stage the Workshop folder without needing vpk.exe.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
& (Join-Path $root 'build-workshop-vpk.ps1') -StageOnly
$stage = Join-Path $root 'dist\stage\alien-swarm-super-bots'
if (-not (Test-Path -LiteralPath (Join-Path $stage 'addoninfo.txt'))) {
    throw 'Stage is missing addoninfo.txt'
}
if (Test-Path -LiteralPath (Join-Path $stage 'cfg')) {
    throw 'Workshop stage must not include cfg files'
}
if (-not (Test-Path -LiteralPath (Join-Path $root 'dist\preview.jpg'))) {
    throw 'Stage did not copy preview.jpg'
}
Write-Host 'workshop-stage ok'
