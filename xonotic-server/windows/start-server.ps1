# Start the dedicated Xonotic server in this window.
[CmdletBinding()]
param(
    [string]$Map
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

Read-XonServerConfig
$install = Get-XonLocalValue 'XONOTIC_INSTALL'
if (-not (Test-XonInstall $install)) {
    throw "No Xonotic install at $install. Run windows\setup.ps1."
}
$exe = Get-XonWindowsServer $install
Write-XonRenderedFiles -GameDir $install -StartMap $Map | Out-Null
$pidFile = Get-XonPidFile $install
if (Test-Path -LiteralPath $pidFile) {
    $old = (Get-Content -LiteralPath $pidFile -TotalCount 1).Trim()
    if ($old -and (Get-Process -Id $old -ErrorAction SilentlyContinue)) {
        Write-XonLog "The server is already running (pid $old)."
        return
    }
}
$pk3 = Get-XonMapsPk3 $install
$missing = @()
foreach ($entry in @(Get-XonRotationEntries (Get-XonServerValue 'rotation' ''))) {
    if (-not (Test-XonMapInPk3 -Pk3 $pk3 -Map $entry.Map)) { $missing += $entry.Map }
}
if ($missing.Count -gt 0) {
    throw "These maps are missing from the map pack, or have no waypoints: $($missing -join ', ')."
}
$userDir = Get-XonUserDir -GameDir $install -Name 'home-server'
$maxPlayers = Get-XonServerValue 'max_clients' '18'
Write-XonLog "Starting $exe"
Write-XonLog 'Bots fill the match after the first map loads.'
$process = Start-Process -FilePath $exe -WorkingDirectory $install -ArgumentList @('-basedir', $install, '-userdir', $userDir, '+set', 'maxplayers', $maxPlayers, '+serverconfig', 'server.cfg') -PassThru -NoNewWindow
Set-Content -LiteralPath $pidFile -Value $process.Id -Encoding ascii
try {
    Wait-Process -Id $process.Id
}
finally {
    if (Test-Path -LiteralPath $pidFile) {
        Remove-Item -LiteralPath $pidFile -Force -ErrorAction SilentlyContinue
    }
}
