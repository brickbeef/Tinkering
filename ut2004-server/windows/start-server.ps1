# Start the dedicated UT2004 server in this window.
[CmdletBinding()]
param(
    [string]$Map,
    [string]$Preset
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

if ($Preset) { $script:U4CliPreset = $Preset }
Read-U4ServerConfig
$install = Get-U4LocalValue 'UT_INSTALL'
if (-not (Test-U4Install $install)) {
    throw "No UT2004 install at $install. Run windows\setup.ps1."
}
$ucc = Get-U4WindowsServer $install
$sys = Split-Path -Parent $ucc
Install-U4SmarterBots -SystemDir $sys
$map = Write-U4RenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient' -StartMap $Map
$mapFile = Join-Path $install "Maps\$map.ut2"
if (-not (Test-Path -LiteralPath $mapFile)) {
    $alt = Get-ChildItem -LiteralPath (Join-Path $install 'Maps') -Filter '*.ut2' -ErrorAction SilentlyContinue |
        Where-Object { $_.BaseName -eq $map } |
        Select-Object -First 1
    if (-not $alt) {
        Write-U4Log "warning: Maps\$map.ut2 is not in this install."
    }
}
$pidFile = Get-U4PidFile $install
if (Test-Path -LiteralPath $pidFile) {
    $old = (Get-Content -LiteralPath $pidFile -TotalCount 1).Trim()
    if ($old -and (Get-Process -Id $old -ErrorAction SilentlyContinue)) {
        Write-U4Log "The server is already running (pid $old)."
        return
    }
}
$url = Get-U4ServerUrl $map
Write-U4Log "Starting $url"
Write-U4Log "Log: $sys\HomeServer.log"
$process = Start-Process -FilePath $ucc -WorkingDirectory $sys -ArgumentList @(
    'server', $url, 'ini=HomeServer.ini', 'userini=HomeUser.ini', 'log=HomeServer.log'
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
