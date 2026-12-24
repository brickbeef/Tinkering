# Start the game client and join the server on this PC.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

Read-U4ServerConfig
$install = Get-U4LocalValue 'UT_INSTALL'
$client = Get-U4WindowsClient $install
if (-not $client) {
    throw "UT2004.exe was not found in $install\System. The dedicated server can still run."
}
$sys = Split-Path -Parent $client
Write-U4RenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient' | Out-Null
Enable-U4ClientVoice -SystemDir $sys
$hostName = Get-U4ServerValue 'join_host' '127.0.0.1'
$port = Get-U4ServerValue 'port' '7777'
$password = Get-U4LocalValue 'GAME_PASSWORD'
$url = "${hostName}:${port}?password=$password"
Write-U4Log "Starting UT2004. It will connect to ${hostName}:${port}."
# HomeUser.ini is not a full User.ini. Passing it as userini would drop binds
# and video settings. Join unmutes the voice keys in the client's User.ini instead.
Start-Process -FilePath $client -WorkingDirectory $sys -ArgumentList $url
