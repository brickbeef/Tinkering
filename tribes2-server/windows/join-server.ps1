# Start the game client and join the server on this PC.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

Read-T2ServerConfig
$install = Get-T2LocalValue 'T2_INSTALL'
$exe = Join-Path $install 'Tribes2.exe'
if (-not (Test-Path -LiteralPath $exe)) {
    throw "Tribes2.exe was not found in $install. The dedicated server can still run."
}
Remove-T2JoinScript -GameDir $install
$port = Get-T2ServerValue 'port' '28000'
$joinArgs = @(Get-T2JoinArgs)
Write-T2Log "Starting Tribes 2 in a window. It will join 127.0.0.1:${port}."
Write-T2Log 'This local join uses LAN mode and sends the game password from setup.'
Start-Process -FilePath $exe -WorkingDirectory $install -ArgumentList $joinArgs
