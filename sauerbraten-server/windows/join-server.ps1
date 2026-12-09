# Start the game client and connect to the server on this PC.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

Read-SauerServerConfig
$install = Get-SauerLocalValue 'SAUER_INSTALL'
$exe = Get-SauerWindowsExe $install
if (-not $exe) {
    throw "sauerbraten.exe was not found in $install. Run windows\setup.ps1."
}
Write-SauerRenderedFiles -GameDir $install | Out-Null
$hostName = Get-SauerServerValue 'join_host' '127.0.0.1'
$port = Get-SauerServerValue 'port' '28785'
Write-SauerLog "Starting Sauerbraten. It will connect to ${hostName}:${port}."
Write-SauerLog 'Bots are added a couple of seconds after the map loads.'
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $exe
$psi.Arguments = '-x"exec home-join.cfg"'
$psi.WorkingDirectory = $install
$psi.UseShellExecute = $true
$process = [System.Diagnostics.Process]::Start($psi)
if (-not $process) { throw "Could not start $exe" }
