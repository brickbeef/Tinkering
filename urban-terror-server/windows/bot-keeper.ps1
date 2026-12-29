# Keeps the Urban Terror server filled with bots at the configured skill.
# Urban Terror 4.3.4's own bot_minplayers stops adding bots at about 7, so this
# helper uses rcon "addbot <name> <skill> <team>" to reach BOT_MIN_PLAYERS, and
# removes a bot when a person joins so the match stays the same size.
# It exits by itself when the dedicated server exits.
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][int]$ServerPid
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Continue'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

$launch = Read-UrTLaunch
$port = 27960
if ($launch.ContainsKey('PORT')) { $port = [int]$launch['PORT'] }
$target = 12
if ($launch.ContainsKey('BOT_MIN_PLAYERS')) { $target = [int]$launch['BOT_MIN_PLAYERS'] }
$skill = 4
if ($launch.ContainsKey('BOT_SKILL')) { $skill = [int]$launch['BOT_SKILL'] }
$mode = 3
if ($launch.ContainsKey('MODE')) { $mode = [int]$launch['MODE'] }
$maxPlayers = 16
if ($launch.ContainsKey('MAX_PLAYERS')) { $maxPlayers = [int]$launch['MAX_PLAYERS'] }

$logPath = Join-Path (Get-UrTRuntimeDir) 'bot-keeper.log'
function Write-KeeperLog([string]$Message) {
    $stamp = Get-Date -Format 'HH:mm:ss'
    Add-Content -LiteralPath $logPath -Value "$stamp $Message" -Encoding ascii
}
Set-Content -LiteralPath $logPath -Value '' -Encoding ascii
Write-KeeperLog "keeper started for server pid $ServerPid, target $target bots, skill $skill, mode $mode"

$names = @($script:UrTBotNames)
$nameIndex = 0
$addToggle = 0
$lastMap = ''

while ($true) {
    $server = Get-Process -Id $ServerPid -ErrorAction SilentlyContinue
    if (-not $server -or $server.ProcessName -notlike 'Quake3-UrT-Ded*') { break }

    $status = Invoke-UrTRcon -Command 'status' -Port $port -TimeoutMs 1000
    if ($status -match 'map:\s*(\S+)') {
        $map = $Matches[1]
        if ($map -ne $lastMap) {
            Write-KeeperLog "map $map"
            $lastMap = $map
            Start-Sleep -Seconds 3
        }
        $players = @(Get-UrTStatusPlayers $status)
        $bots = @($players | Where-Object { $_.IsBot })
        $humans = @($players | Where-Object { -not $_.IsBot })
        $want = $target - $humans.Count
        $room = $maxPlayers - $humans.Count - 1
        if ($want -gt $room) { $want = $room }
        if ($want -lt 0) { $want = 0 }

        if ($bots.Count -lt $want) {
            $used = @($players | ForEach-Object { $_.Name.ToLowerInvariant() })
            $pick = $null
            for ($k = 0; $k -lt $names.Count; $k++) {
                $cand = $names[($nameIndex + $k) % $names.Count]
                if ($used -notcontains $cand) { $pick = $cand; $nameIndex = ($nameIndex + $k + 1) % $names.Count; break }
            }
            if (-not $pick) { $pick = $names[$nameIndex % $names.Count]; $nameIndex++ }
            $team = 'free'
            if ($mode -ne 0 -and $mode -ne 1) {
                $team = if ($addToggle % 2 -eq 0) { 'red' } else { 'blue' }
                $addToggle++
            }
            [void](Invoke-UrTRcon -Command "addbot $pick $skill $team 50" -Port $port -TimeoutMs 800)
            Write-KeeperLog "addbot $pick $skill $team (bots $($bots.Count), humans $($humans.Count), want $want)"
            Start-Sleep -Seconds 2
            continue
        }
        elseif ($bots.Count -gt $want -and $bots.Count -gt 0) {
            $victim = $bots[-1]
            [void](Invoke-UrTRcon -Command "clientkick $($victim.Slot)" -Port $port -TimeoutMs 800)
            Write-KeeperLog "removed bot slot $($victim.Slot) (bots $($bots.Count), humans $($humans.Count), want $want)"
        }
    }
    Start-Sleep -Seconds 5
}
Write-KeeperLog 'server exited, keeper stopping'
