# Start the Urban Terror dedicated bot server in the background (minimized console).
[CmdletBinding()]
param(
    [string]$Map
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

$game = Get-UrTGameDir
if (-not (Test-UrTInstall $game)) { throw "Urban Terror is not installed in $game. Run windows\setup.ps1 first." }

$running = Get-UrTServerProcess
if ($running) {
    Write-UrTLog "The Urban Terror server is already running (pid $($running.Id))."
    return
}

$installed = @(Get-UrTInstalledMaps $game)
$rendered = Write-UrTRenderedFiles -Installed $installed -StartMap $Map
$serverHome = Get-UrTServerHome
New-Item -ItemType Directory -Force -Path (Join-Path $serverHome 'q3ut4') | Out-Null
foreach ($log in 'q3ut4\games.log', 'q3ut4\qconsole.log') {
    Remove-Item -LiteralPath (Join-Path $serverHome $log) -Force -ErrorAction SilentlyContinue
}

$exe = Join-Path $game $script:UrTServerExe
$argList = @('+set', 'fs_basepath', $game, '+set', 'fs_homepath', $serverHome, '+set', 'net_port', [string]$rendered.Port, '+set', 'dedicated', '1', '+exec', 'server.cfg')
$proc = Start-Process -FilePath $exe -WorkingDirectory $game -ArgumentList $argList -WindowStyle Minimized -PassThru
Set-Content -LiteralPath (Get-UrTServerPidFile) -Value $proc.Id -Encoding ascii

# Wait until the server answers rcon, then start the hidden bot keeper.
$ready = $false
for ($i = 0; $i -lt 40; $i++) {
    Start-Sleep -Milliseconds 750
    if ($proc.HasExited) { break }
    $status = Invoke-UrTRcon -Command 'status' -Port $rendered.Port -TimeoutMs 800
    if ($status -match 'map:') { $ready = $true; break }
}
if ($proc.HasExited) {
    Remove-Item -LiteralPath (Get-UrTServerPidFile) -Force -ErrorAction SilentlyContinue
    throw 'The dedicated server exited right after starting. See runtime\server\q3ut4\qconsole.log.'
}

$keeper = Join-Path $PSScriptRoot 'bot-keeper.ps1'
$psExe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$kp = Start-Process -FilePath $psExe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', ('"' + $keeper + '"'), '-ServerPid', [string]$proc.Id) -WindowStyle Hidden -PassThru
Set-Content -LiteralPath (Get-UrTKeeperPidFile) -Value $kp.Id -Encoding ascii

Write-UrTLog "Urban Terror server started (pid $($proc.Id))."
Write-UrTLog "  Map: $($rendered.StartMap)   Mode: $($rendered.Mode)   Port: $($rendered.Port)"
Write-UrTLog "  Bots: filling to $($rendered.Bots) at skill $($rendered.Skill)   Friendly fire: off"
if (-not $ready) { Write-UrTLog '  The server has not answered yet; bots will be added as soon as it does.' }
Write-UrTLog "  Join from the game: Urban Terror.lnk -> Play -> Local, or connect 127.0.0.1:$($rendered.Port)"
