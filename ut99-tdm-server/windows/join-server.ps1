# Start the game client and join the server on this PC.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

Read-UTServerConfig
$install = Get-UTLocalValue 'UT_INSTALL'
$client = Join-Path $install 'System\UnrealTournament.exe'
if (-not (Test-Path -LiteralPath $client)) {
    throw "UnrealTournament.exe was not found in $install\System. The dedicated server can still run."
}
$port = Get-UTServerValue 'port' '7777'
$password = Get-UTLocalValue 'GAME_PASSWORD'
$url = "unreal://127.0.0.1:${port}?password=$password"
Start-Process -FilePath $client -WorkingDirectory (Split-Path -Parent $client) -ArgumentList $url
