# Launch Daggerfall Unity from the folder setup installed.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

$install = Get-DFUSavedInstall
$exe = Get-DFUEngineExe $install
if (-not $exe) {
    throw "Daggerfall Unity is not installed at $install. Run windows\setup.ps1."
}
Write-DFULog "Starting $exe"
Start-Process -FilePath $exe -WorkingDirectory $install | Out-Null
