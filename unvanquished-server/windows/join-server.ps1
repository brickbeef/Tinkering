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
Write-UnvLog 'Bot orders: F5 follow, F6 attack, F7 defend, F8 build, F9 stay here, F10 default. F12 skips the map.'
Write-UnvLog 'Bot skill: Page Up raises it, Page Down lowers it, Insert returns it to 6. The numpad binds still work.'
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $exe
$psi.Arguments = "-homepath `"$homePath`" -pakpath `"$pakPath`" -set fs_extrapaks alienswarm -set password `"$gamePass`" -set rcon.client.password `"$adminPass`" +exec bot-orders.cfg +connect ${hostName}:${port}"
$psi.WorkingDirectory = $install
$psi.UseShellExecute = $true
$process = [System.Diagnostics.Process]::Start($psi)
if (-not $process) { throw "Could not start $exe" }
# Bot mumble speech follows the server log. Does nothing if the watcher already runs.
Start-UnvBotVoice
