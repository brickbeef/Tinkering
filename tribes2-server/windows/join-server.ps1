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
Write-T2JoinScript -GameDir $install
$port = Get-T2ServerValue 'port' '28000'
$mod = Get-T2ModName
Write-T2Log "Starting Tribes 2. It will try to join 127.0.0.1:${port}."
Write-T2Log 'The first time, create a free TribesNEXT account in the game. If it asks for a server password, use the game password from setup.'
Start-Process -FilePath $exe -WorkingDirectory $install -ArgumentList @('-mod', $mod)
