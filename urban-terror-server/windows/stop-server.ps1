# Stop the Urban Terror dedicated server and its bot keeper.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

$keeper = Get-UrTKeeperProcess
if ($keeper) {
    Stop-Process -Id $keeper.Id -Force -ErrorAction SilentlyContinue
}
Remove-Item -LiteralPath (Get-UrTKeeperPidFile) -Force -ErrorAction SilentlyContinue

$server = Get-UrTServerProcess
if (-not $server) {
    Remove-Item -LiteralPath (Get-UrTServerPidFile) -Force -ErrorAction SilentlyContinue
    Write-UrTLog 'The Urban Terror server is not running.'
    return
}
$launch = Read-UrTLaunch
$port = 27960
if ($launch.ContainsKey('PORT')) { $port = [int]$launch['PORT'] }
try { [void](Invoke-UrTRcon -Command 'quit' -Port $port -TimeoutMs 600) } catch { }
$deadline = (Get-Date).AddSeconds(8)
while ((Get-Date) -lt $deadline -and (Get-Process -Id $server.Id -ErrorAction SilentlyContinue)) { Start-Sleep -Milliseconds 500 }
if (Get-Process -Id $server.Id -ErrorAction SilentlyContinue) {
    Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 500
}
Remove-Item -LiteralPath (Get-UrTServerPidFile) -Force -ErrorAction SilentlyContinue
Write-UrTLog 'Urban Terror server stopped.'
