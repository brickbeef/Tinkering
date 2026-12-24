# Start the dedicated Sauerbraten server in this window.
[CmdletBinding()]
param(
    [string]$Map
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

Read-SauerServerConfig
$install = Get-SauerLocalValue 'SAUER_INSTALL'
if (-not (Test-SauerInstall $install)) {
    throw "No Sauerbraten install at $install. Run windows\setup.ps1."
}
$exe = Get-SauerWindowsExe $install
Write-SauerRenderedFiles -GameDir $install -StartMap $Map | Out-Null
$pidFile = Get-SauerPidFile $install
if (Test-Path -LiteralPath $pidFile) {
    $old = (Get-Content -LiteralPath $pidFile -TotalCount 1).Trim()
    if ($old -and (Get-Process -Id $old -ErrorAction SilentlyContinue)) {
        Write-SauerLog "The server is already running (pid $old)."
        return
    }
}
$missing = @()
foreach ($raw in ((Get-SauerServerValue 'rotation' '') -split ',')) {
    $item = $raw.Trim()
    if (-not $item) { continue }
    $colon = $item.IndexOf(':')
    if ($colon -lt 1) { continue }
    $map = $item.Substring($colon + 1).Trim()
    $ogz = Join-Path $install "packages\base\$map.ogz"
    if (-not (Test-Path -LiteralPath $ogz)) { $missing += $map }
}
if ($missing.Count -gt 0) {
    throw "These maps are not in packages\base: $($missing -join ', ')."
}
Write-SauerLog "Starting $exe -d"
Write-SauerLog 'Bots are not in the match until a player joins. Use Join Sauerbraten.'
$process = Start-Process -FilePath $exe -WorkingDirectory $install -ArgumentList @('-gserver-log.txt', '-d') -PassThru -NoNewWindow
Set-Content -LiteralPath $pidFile -Value $process.Id -Encoding ascii
try {
    Wait-Process -Id $process.Id
}
finally {
    if (Test-Path -LiteralPath $pidFile) {
        Remove-Item -LiteralPath $pidFile -Force -ErrorAction SilentlyContinue
    }
}
