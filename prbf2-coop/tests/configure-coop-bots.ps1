# Apply a Local Co-op preset and restore defaults against a mock install.
Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'lib\Common.ps1')

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("prbf2-test-" + [guid]::NewGuid().ToString('N'))
$game = Join-Path $tmp 'game'
$docs = Join-Path $tmp 'Documents'
$state = Join-Path $tmp 'state'
$profileDir = Join-Path $docs 'ProjectReality\Profiles\0001'
New-Item -ItemType Directory -Force -Path (Join-Path $game 'mods\pr\ai') | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $game 'mods\pr\settings') | Out-Null
New-Item -ItemType Directory -Force -Path $profileDir | Out-Null
New-Item -ItemType Directory -Force -Path $state | Out-Null

$aiPath = Join-Path $game 'mods\pr\ai\AIDefault.ai'
$modSettings = Join-Path $game 'mods\pr\settings\ServerSettings.con'
$maplist = Join-Path $game 'mods\pr\settings\maplist.con'
$profileSettings = Join-Path $profileDir 'ServerSettings.con'
$launcher = Join-Path $game 'PRLauncher.exe'

$originalAi = @"
rem *** PRSP Ai ***
aiSettings.setNSides 2
aiSettings.setAutoSpawnBots 1
rem aiSettings.setMaxNBots 64
rem aiSettings.maxBotsIncludeHumans 1
rem aiSettings.setBotSkill 0.4
rem aiSettings.overrideMenuSettings 1
run botnames.ai
"@
$originalMod = @"
sv.maxPlayers 64
sv.coopBotCount 16
sv.coopBotRatio 50
sv.coopBotDifficulty 50
sv.ticketRatio 100
sv.spawnTime 15
"@
$originalMaplist = @"
mapList.append kashan_desert gpm_coop 16
mapList.append lashkar gpm_coop 16
mapList.append ramiel gpm_coop 16
mapList.append muttrah_city_2 gpm_coop 64
"@
$originalProfile = @"
GameServerSettings.setMaxPlayers 1
GameServerSettings.setCoopBotCount 16
GameServerSettings.setCoopBotRatio 50
GameServerSettings.setCoopBotDifficulty 50
GameServerSettings.setTicketRatio 100
GameServerSettings.setSpawnTime 15
"@

Set-Content -LiteralPath $aiPath -Value $originalAi -Encoding ascii
Set-Content -LiteralPath $modSettings -Value $originalMod -Encoding ascii
Set-Content -LiteralPath $maplist -Value $originalMaplist -Encoding ascii
Set-Content -LiteralPath $profileSettings -Value $originalProfile -Encoding ascii
Set-Content -LiteralPath $launcher -Value 'mock' -Encoding ascii

$env:PRBF2_PROJECT_ROOT = $root
$env:PRBF2_STATE_DIR = $state
$env:PRBF2_DOCUMENTS_DIR = $docs
$env:PRBF2_GAME_DIR = $game
$env:LOCALAPPDATA = $tmp

function Assert-Contains {
    param([string]$Path, [string]$Pattern, [string]$Message)
    $text = [System.IO.File]::ReadAllText($Path)
    if ($text -notmatch $Pattern) { throw $Message }
}

function Assert-NotContains {
    param([string]$Path, [string]$Pattern, [string]$Message)
    $text = [System.IO.File]::ReadAllText($Path)
    if ($text -match $Pattern) { throw $Message }
}

function Invoke-Prbf2Configure {
    param([string[]]$ArgumentList)
    $configure = Join-Path $root 'configure-coop-bots.ps1'
    $argList = @('-NoProfile', '-File', $configure) + $ArgumentList
    $exe = (Get-Process -Id $PID).Path
    & $exe @argList
    if ($LASTEXITCODE -ne 0) { throw "configure exited $LASTEXITCODE" }
}

try {
    Invoke-Prbf2Configure -ArgumentList @(
        '-InstallPath', $game, '-Preset', '64',
        '-TeamRatio', '100', '-MaxPlayers', '4', '-TicketRatio', '150', '-SpawnTime', '20'
    )

    Assert-Contains $aiPath '(?m)^aiSettings\.overrideMenuSettings 1\r?$' 'overrideMenuSettings was not enabled'
    Assert-Contains $aiPath '(?m)^aiSettings\.setMaxNBots 64\r?$' 'setMaxNBots was not set to 64'
    Assert-Contains $aiPath '(?m)^aiSettings\.maxBotsIncludeHumans 0\r?$' 'maxBotsIncludeHumans was not set to 0'
    Assert-Contains $aiPath '(?m)^aiSettings\.setBotSkill 0\.85\r?$' 'setBotSkill was not set to 0.85'
    Assert-NotContains $aiPath '(?m)^rem aiSettings\.setMaxNBots' 'commented setMaxNBots was left in place'

    Assert-Contains $modSettings '(?m)^sv\.maxPlayers 4\r?$' 'mod maxPlayers was not set'
    Assert-Contains $modSettings '(?m)^sv\.coopBotCount 32\r?$' 'mod coopBotCount was not set'
    Assert-Contains $modSettings '(?m)^sv\.coopBotRatio 100\r?$' 'mod coopBotRatio was not set'
    Assert-Contains $modSettings '(?m)^sv\.coopBotDifficulty 85\r?$' 'mod coopBotDifficulty was not set'
    Assert-Contains $modSettings '(?m)^sv\.ticketRatio 150\r?$' 'mod ticketRatio was not set'
    Assert-Contains $modSettings '(?m)^sv\.spawnTime 20\r?$' 'mod spawnTime was not set'
    Assert-Contains $modSettings '(?m)^sv\.soldierFriendlyFire 0\r?$' 'mod soldier friendly fire was not turned off'
    Assert-Contains $modSettings '(?m)^sv\.vehicleFriendlyFire 0\r?$' 'mod vehicle friendly fire was not turned off'
    Assert-Contains $modSettings '(?m)^sv\.soldierSplashFriendlyFire 0\r?$' 'mod soldier splash friendly fire was not turned off'
    Assert-Contains $modSettings '(?m)^sv\.vehicleSplashFriendlyFire 0\r?$' 'mod vehicle splash friendly fire was not turned off'
    Assert-Contains $modSettings '(?m)^sv\.friendlyFireWithMines 0\r?$' 'mod mine friendly fire was not turned off'

    Assert-Contains $profileSettings '(?m)^GameServerSettings\.setMaxPlayers 4\r?$' 'profile maxPlayers was not set'
    Assert-Contains $profileSettings '(?m)^GameServerSettings\.setCoopBotCount 32\r?$' 'profile coopBotCount was not set'
    Assert-Contains $profileSettings '(?m)^GameServerSettings\.setCoopBotDifficulty 85\r?$' 'profile difficulty was not set'
    Assert-Contains $profileSettings '(?m)^GameServerSettings\.setSoldierFriendlyFire 0\r?$' 'profile soldier friendly fire was not turned off'
    Assert-Contains $profileSettings '(?m)^GameServerSettings\.setVehicleSplashFriendlyFire 0\r?$' 'profile vehicle splash friendly fire was not turned off'

    $mapText = [System.IO.File]::ReadAllText($maplist)
    if ($mapText -notmatch '(?m)^mapList\.append (kashan_desert|lashkar|ramiel|muttrah_city_2) gpm_coop ') {
        throw 'maplist start map was not a co-op entry'
    }
    $firstMap = ([regex]::Match($mapText, '(?m)^mapList\.append (\S+) gpm_coop ')).Groups[1].Value
    if (@('kashan_desert', 'lashkar', 'ramiel', 'muttrah_city_2') -notcontains $firstMap) {
        throw "random maplist start was $firstMap"
    }

    $backupAi = Get-Prbf2BackupPath -GameDir $game -SourcePath $aiPath
    if (-not (Test-Path -LiteralPath $backupAi)) { throw 'AIDefault.ai backup was not created' }
    $backupText = [System.IO.File]::ReadAllText($backupAi)
    if ($backupText -notmatch 'rem aiSettings\.setMaxNBots 64') { throw 'backup did not keep the original AIDefault.ai' }

    Invoke-Prbf2Configure -ArgumentList @(
        '-InstallPath', $game, '-Preset', '32', '-Skill', '0.4', '-TeamRatio', '50', '-Map', 'ramiel'
    )
    $mapText = [System.IO.File]::ReadAllText($maplist)
    if ($mapText -notmatch '(?m)^mapList\.append ramiel gpm_coop 16\r?$') {
        throw ' -Map ramiel did not become the first maplist entry'
    }
    Assert-Contains $aiPath '(?m)^aiSettings\.setMaxNBots 32\r?$' 'second preset did not set 32 bots'
    Assert-Contains $modSettings '(?m)^sv\.coopBotCount 16\r?$' 'second preset did not set coopBotCount 16'
    Assert-Contains $modSettings '(?m)^sv\.coopBotRatio 50\r?$' 'team ratio override failed'
    $backupText = [System.IO.File]::ReadAllText($backupAi)
    if ($backupText -notmatch 'rem aiSettings\.setMaxNBots 64') { throw 'second apply overwrote the original backup' }

    Invoke-Prbf2Configure -ArgumentList @('-InstallPath', $game, '-RestoreDefaults')

    $restoredAi = [System.IO.File]::ReadAllText($aiPath)
    $restoredMod = [System.IO.File]::ReadAllText($modSettings)
    $restoredProfile = [System.IO.File]::ReadAllText($profileSettings)
    if ($restoredAi -notmatch 'rem aiSettings\.setMaxNBots 64') { throw 'AIDefault.ai was not restored' }
    if ($restoredMod -notmatch 'sv\.coopBotCount 16') { throw 'mod ServerSettings.con was not restored' }
    if ($restoredProfile -notmatch 'GameServerSettings\.setCoopBotCount 16') { throw 'profile ServerSettings.con was not restored' }
    $restoredMaplist = [System.IO.File]::ReadAllText($maplist)
    if ($restoredMaplist -notmatch 'mapList\.append kashan_desert gpm_coop 16') { throw 'maplist.con was not restored' }

    $preset90 = Get-Prbf2Preset -BotCount 90
    if ($preset90.MaxNBots -ne 90 -or $preset90.CoopBotCount -ne 45) { throw '90 preset math is wrong' }
    $skill = ConvertTo-Prbf2Skill -Skill 0.8
    if ($skill.Difficulty -ne 80) { throw 'skill 0.8 did not map to difficulty 80' }

    Write-Host 'configure-coop-bots checks passed'
}
finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
