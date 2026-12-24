# Start the dedicated Team Deathmatch server in this window.
[CmdletBinding()]
param(
    [string]$Map
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

Read-UTServerConfig
$install = Get-UTLocalValue 'UT_INSTALL'
if (-not (Test-UTInstall $install)) {
    throw "No UT99 install at $install. Run windows\setup.ps1."
}
$ucc = Join-Path $install 'System\ucc.exe'
$sys = Split-Path -Parent $ucc
$map = Write-UTRenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient' -StartMap $Map
$mapFile = Join-Path $install "Maps\$map.unr"
if (-not (Test-Path -LiteralPath $mapFile)) {
    Write-UTLog "warning: Maps\$map.unr is not in this install."
}
$pidFile = Join-Path $sys 'TDMServer.pid'
if (Test-Path -LiteralPath $pidFile) {
    $old = (Get-Content -LiteralPath $pidFile -TotalCount 1).Trim()
    if ($old -and (Get-Process -Id $old -ErrorAction SilentlyContinue)) {
        Write-UTLog "The server is already running (pid $old)."
        return
    }
}
$maxPlayers = Get-UTServerValue 'max_players' '18'
$url = "${map}?game=Botpack.TeamGamePlus?MaxPlayers=$maxPlayers"
Write-UTLog "Starting $url"
Write-UTLog "Log: $sys\TDMServer.log"
$process = Start-Process -FilePath $ucc -WorkingDirectory $sys -ArgumentList @(
    'server', $url, 'ini=TDMServer.ini', 'userini=TDMUser.ini', 'log=TDMServer.log'
) -PassThru -NoNewWindow
Set-Content -LiteralPath $pidFile -Value $process.Id -Encoding ascii
try {
    Wait-Process -Id $process.Id
}
finally {
    if (Test-Path -LiteralPath $pidFile) {
        Remove-Item -LiteralPath $pidFile -Force -ErrorAction SilentlyContinue
    }
}
