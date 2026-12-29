# Start the dedicated Unvanquished server in this window.
[CmdletBinding()]
param(
    [string]$Map
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

Read-UnvServerConfig
$install = Get-UnvLocalValue 'UNV_INSTALL'
if (-not (Test-UnvInstall $install)) {
    throw "No Unvanquished install at $install. Run windows\setup.ps1."
}
$exe = Get-UnvWindowsServer $install
Write-UnvRenderedFiles -GameDir $install -StartMap $Map | Out-Null
$pidFile = Get-UnvPidFile $install
if (Test-Path -LiteralPath $pidFile) {
    $old = (Get-Content -LiteralPath $pidFile -TotalCount 1).Trim()
    if ($old -and (Get-Process -Id $old -ErrorAction SilentlyContinue)) {
        Write-UnvLog "The server is already running (pid $old)."
        Start-UnvBotVoice
        return
    }
}
$missing = @()
foreach ($map in @(Get-UnvMapList (Get-UnvServerValue 'maps' ''))) {
    if (-not (Test-UnvMapPresent -Root $install -Map $map)) { $missing += $map }
}
if ($missing.Count -gt 0) {
    throw "These maps are not in pkg: $($missing -join ', ')."
}
foreach ($map in @(Get-UnvPresentCommunityMaps -GameDir $install)) {
    if (-not (Test-UnvMapPresent -Root $install -Map $map)) {
        Write-UnvLog "Community map $map is listed but its package is missing. Leaving it out of this start."
    }
}
$homePath = Get-UnvHomePath -GameDir $install -Name 'home-server'
$pakPath = Join-Path $install 'pkg'
$port = Get-UnvServerValue 'port' '27960'
$launchArgs = @(
    '-homepath', $homePath,
    '-pakpath', $pakPath,
    '-set', 'fs_extrapaks', 'alienswarm',
    '-set', 'net_port', $port,
    '-set', 'net_port6', $port,
    '+exec', 'server.cfg'
)
Write-UnvLog "Starting $exe"
Write-UnvLog 'Bots fill Humans and Aliens after the first map loads.'
$process = Start-Process -FilePath $exe -WorkingDirectory $install -ArgumentList $launchArgs -PassThru -NoNewWindow
Set-Content -LiteralPath $pidFile -Value $process.Id -Encoding ascii
Start-UnvBotVoice
try {
    Wait-Process -Id $process.Id
}
finally {
    if (Test-Path -LiteralPath $pidFile) {
        Remove-Item -LiteralPath $pidFile -Force -ErrorAction SilentlyContinue
    }
}
