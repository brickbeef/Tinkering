# Toggle the Urban Terror dedicated bot server: stop it if running, otherwise start it.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

$server = Get-UrTServerProcess
if ($server) {
    Write-UrTLog 'Stopping the Urban Terror server...'
    & (Join-Path $PSScriptRoot 'stop-server.ps1')
}
else {
    Write-UrTLog 'Starting the Urban Terror server...'
    & (Join-Path $PSScriptRoot 'start-server.ps1')
}
Write-Host ''
Write-Host 'This window closes in 8 seconds.'
Start-Sleep -Seconds 8
