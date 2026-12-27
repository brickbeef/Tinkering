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
$port = [int](Get-T2ServerValue 'port' '28000')

# Auto-start the local dedicated bot server if it is not already listening on $port.
$listening = Get-NetUDPEndpoint -LocalPort $port -ErrorAction SilentlyContinue
if (-not $listening) {
    Write-T2Log "Dedicated server is not running on UDP $port; starting it first..."
    $startScript = Join-Path $PSScriptRoot 'start-server.ps1'
    Start-Process -FilePath 'powershell.exe' -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $startScript) -WindowStyle Minimized | Out-Null
    $deadline = (Get-Date).AddSeconds(20)
    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Milliseconds 500
        if (Get-NetUDPEndpoint -LocalPort $port -ErrorAction SilentlyContinue) {
            Start-Sleep -Seconds 2
            break
        }
    }
}

$joinArgs = @(Get-T2JoinArgs)
Write-T2Log "Starting Tribes 2 in a window. It will join 127.0.0.1:${port}."
Write-T2Log 'This local join uses LAN mode and sends the game password from setup.'
Start-Process -FilePath $exe -WorkingDirectory $install -ArgumentList $joinArgs