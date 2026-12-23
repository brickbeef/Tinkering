# Start the game client and connect to the server on this PC.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

Read-EtServerConfig
$install = Get-EtLocalValue 'ET_INSTALL'
$exe = Get-EtWindowsClient $install
if (-not $exe) {
    throw "etl.exe was not found in $install. Run windows\setup.ps1."
}
Write-EtRenderedFiles -GameDir $install | Out-Null
$hostName = Get-EtServerValue 'join_host' '127.0.0.1'
$port = Get-EtServerValue 'port' '27960'
$gamePass = Get-EtLocalValue 'GAME_PASSWORD'
$homePath = Get-EtHomePath -GameDir $install -Name 'home-client'
Write-EtLog "Starting ET: Legacy. It will connect to ${hostName}:${port}."
Write-EtLog 'The match is already filled with Omni-bot players.'
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $exe
$psi.Arguments = "+set fs_basepath `"$install`" +set fs_homepath `"$homePath`" +set password `"$gamePass`" +connect ${hostName}:${port}"
$psi.WorkingDirectory = $install
$psi.UseShellExecute = $true
$process = [System.Diagnostics.Process]::Start($psi)
if (-not $process) { throw "Could not start $exe" }
