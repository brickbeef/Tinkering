# Start the dedicated ET: Legacy server in this window.
[CmdletBinding()]
param(
    [string]$Map
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

Read-EtServerConfig
$install = Get-EtLocalValue 'ET_INSTALL'
if (-not (Test-EtInstall $install)) {
    throw "No ET: Legacy install at $install. Run windows\setup.ps1."
}
$exe = Get-EtWindowsServer $install
Write-EtRenderedFiles -GameDir $install -StartMap $Map | Out-Null
$pidFile = Get-EtPidFile $install
if (Test-Path -LiteralPath $pidFile) {
    $old = (Get-Content -LiteralPath $pidFile -TotalCount 1).Trim()
    if ($old -and (Get-Process -Id $old -ErrorAction SilentlyContinue)) {
        Write-EtLog "The server is already running (pid $old)."
        return
    }
}
$missing = @()
foreach ($map in @(Get-EtMapList (Get-EtServerValue 'maps' ''))) {
    $way = Join-Path $install "legacy\omni-bot\et\nav\$map.way"
    if (-not (Test-Path -LiteralPath $way)) { $missing += $map }
}
if ($missing.Count -gt 0 -and [int](Get-EtServerValue 'bot_count' '18') -gt 0) {
    throw "These maps have no Omni-bot waypoint file: $($missing -join ', ')."
}
$homePath = Get-EtHomePath -GameDir $install -Name 'home-server'
$port = Get-EtServerValue 'port' '27960'
$launchArgs = @(
    '+set', 'dedicated', '1',
    '+set', 'fs_basepath', $install,
    '+set', 'fs_homepath', $homePath,
    '+set', 'net_port', $port,
    '+exec', 'home-server.cfg'
)
Write-EtLog "Starting $exe"
Write-EtLog 'Omni-bot fills the match after the first map loads.'
$process = Start-Process -FilePath $exe -WorkingDirectory $install -ArgumentList $launchArgs -PassThru -NoNewWindow
Set-Content -LiteralPath $pidFile -Value $process.Id -Encoding ascii
try {
    Wait-Process -Id $process.Id
}
finally {
    if (Test-Path -LiteralPath $pidFile) {
        Remove-Item -LiteralPath $pidFile -Force -ErrorAction SilentlyContinue
    }
}
