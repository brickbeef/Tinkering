# Start the dedicated Tribes 2 server in this window.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

Read-T2ServerConfig
$install = Get-T2LocalValue 'T2_INSTALL'
if (-not (Test-T2Install $install)) {
    throw "No Tribes 2 install at $install. Run windows\setup.ps1."
}
$exe = Join-Path $install 'Tribes2.exe'
if ((Get-T2BotPack) -eq 'advbasebots' -and -not (Test-T2AdvBotsPresent $install)) {
    throw 'bot_pack=advbasebots, but the pack is not installed. Run windows\setup.ps1 again.'
}
$map = Write-T2RenderedFiles -GameDir $install
$nav = Join-Path $install "terrains\$map.nav"
$packNav = Join-Path $install "advbasebots\terrains\$map.nav"
if (-not (Test-Path -LiteralPath $nav) -and -not (Test-Path -LiteralPath $packNav)) {
    Write-T2Log "warning: terrains\$map.nav is not a loose file. Bots only play a map that has a navigation graph."
}
$pidFile = Join-Path $install 'HomeServer.pid'
if (Test-Path -LiteralPath $pidFile) {
    $old = (Get-Content -LiteralPath $pidFile -TotalCount 1).Trim()
    if ($old -and (Get-Process -Id $old -ErrorAction SilentlyContinue)) {
        Write-T2Log "The server is already running (pid $old)."
        return
    }
}
$launch = Get-T2LaunchArgs
$argumentList = $launch.Split(' ')
Write-T2Log ("Starting " + ($argumentList -join ' '))
$process = Start-Process -FilePath $exe -WorkingDirectory $install -ArgumentList $argumentList -PassThru -NoNewWindow
Set-Content -LiteralPath $pidFile -Value $process.Id -Encoding ascii
try {
    Wait-Process -Id $process.Id
}
finally {
    if (Test-Path -LiteralPath $pidFile) {
        Remove-Item -LiteralPath $pidFile -Force -ErrorAction SilentlyContinue
    }
}
