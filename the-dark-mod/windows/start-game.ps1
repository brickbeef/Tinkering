# Launch The Dark Mod from the folder setup installed.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

$install = Get-TdmSavedInstall
$exe = Get-TdmEngineExe $install
if (-not $exe) {
    throw "The Dark Mod is not installed at $install. Run windows\setup.ps1."
}
Write-TdmLog "Starting $exe"
Start-Process -FilePath $exe -WorkingDirectory $install | Out-Null
