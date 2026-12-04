# Stop the dedicated server started by start-server.ps1.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

Read-UTServerConfig
$install = Get-UTLocalValue 'UT_INSTALL'
$pidFile = Join-Path $install 'System\TDMServer.pid'
if (-not (Test-Path -LiteralPath $pidFile)) {
    Write-UTLog 'The server is not running. Closing the server window also stops it.'
    return
}
$serverPid = (Get-Content -LiteralPath $pidFile -TotalCount 1).Trim()
$running = $false
if ($serverPid) {
    $running = [bool](Get-Process -Id $serverPid -ErrorAction SilentlyContinue)
}
if (-not $running) {
    Remove-Item -LiteralPath $pidFile -Force -ErrorAction SilentlyContinue
    Write-UTLog 'The server is not running.'
    return
}
Stop-Process -Id $serverPid -ErrorAction SilentlyContinue
$deadline = (Get-Date).AddSeconds(15)
while ((Get-Date) -lt $deadline) {
    if (-not (Get-Process -Id $serverPid -ErrorAction SilentlyContinue)) { break }
    Start-Sleep -Seconds 1
}
if (Get-Process -Id $serverPid -ErrorAction SilentlyContinue) {
    Stop-Process -Id $serverPid -Force -ErrorAction SilentlyContinue
}
Remove-Item -LiteralPath $pidFile -Force -ErrorAction SilentlyContinue
Write-UTLog 'Server stopped.'
