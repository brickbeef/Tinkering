# Start the game client and connect to the server on this PC.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

Read-UnvServerConfig
$install = Get-UnvLocalValue 'UNV_INSTALL'
$exe = Get-UnvWindowsClient $install
if (-not $exe) {
    throw "daemon.exe was not found in $install. Run windows\setup.ps1."
}
Write-UnvRenderedFiles -GameDir $install | Out-Null
Write-UnvClientFiles -GameDir $install
$hostName = Get-UnvServerValue 'join_host' '127.0.0.1'
$port = Get-UnvServerValue 'port' '27960'
$gamePass = Get-UnvLocalValue 'GAME_PASSWORD'
$adminPass = Get-UnvLocalValue 'ADMIN_PASSWORD'
$homePath = Get-UnvHomePath -GameDir $install -Name 'home-client'
$pakPath = Join-Path $install 'pkg'
Write-UnvLog "Starting Unvanquished. It will connect to ${hostName}:${port}."
Write-UnvLog 'The match is already filled with bots on Humans and Aliens.'
Write-UnvLog 'Bot orders are on the numpad. KP_1 follows, KP_2 attacks, KP_3 defends, KP_4 builds.'
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $exe
$psi.Arguments = "-homepath `"$homePath`" -pakpath `"$pakPath`" -set password `"$gamePass`" -set rcon.client.password `"$adminPass`" +exec bot-orders.cfg +connect ${hostName}:${port}"
$psi.WorkingDirectory = $install
$psi.UseShellExecute = $true
$process = [System.Diagnostics.Process]::Start($psi)
if (-not $process) { throw "Could not start $exe" }
