# Render the dedicated-server files and check the private-server defaults.
Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'windows\lib\Common.ps1')

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("unv-test-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
try {
    $env:UNV_CONFIG_DIR = $tmp
    $env:UNV_PROJECT_ROOT = $root
    foreach ($name in @(
            'server.conf', 'server.cfg.template', 'maprotation.cfg.template', 'map-default.cfg',
            'default.bt', 'chatter.bt', 'home_attack.bt', 'home_defend.bt', 'home_build.bt',
            'home_follow.bt', 'bot-orders.cfg', 'community-maps.tsv'
        )) {
        Copy-Item -LiteralPath (Join-Path $root "config\$name") -Destination (Join-Path $tmp $name)
    }
    $envLines = @(
        'UNV_INSTALL=/tmp/unv-test'
        'ADMIN_PASSWORD=AdminPass1234567890'
        'GAME_PASSWORD=GamePass1234567890'
        'PASSWORDS_SHOWN=1'
    )
    Set-Content -LiteralPath (Join-Path $tmp 'local.env') -Value $envLines -Encoding ascii

    $script:ServerConf = @{}
    $script:LocalConf = @{}
    $confPathInit = Join-Path $tmp 'server.conf'
    $pinned = [System.IO.File]::ReadAllText($confPathInit).Replace('start_map=random', 'start_map=plat23')
    [System.IO.File]::WriteAllText($confPathInit, $pinned)
    Read-UnvConfFile -Path (Join-Path $tmp 'server.conf') -Target $script:ServerConf
    Read-UnvConfFile -Path (Join-Path $tmp 'local.env') -Target $script:LocalConf
    $game = Join-Path $tmp 'game'
    Write-UnvRenderedFiles -GameDir $game | Out-Null
    Write-UnvClientFiles -GameDir $game
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\config\server.cfg'))
    $rotation = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\game\maprotation.cfg'))
    $mapcfg = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\config\map\default.cfg'))
    $squad = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\config\squad.cfg'))
    $bt = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\game\bots\default.bt'))
    $orders = [System.IO.File]::ReadAllText((Join-Path $game 'home-client\config\bot-orders.cfg'))
    $attack = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\game\bots\home_attack.bt'))

    function Assert-Has([string]$Needle, [string]$Haystack, [string]$Label) {
        if (-not $Haystack.Contains($Needle)) { throw "missing [$Needle] in $Label" }
    }
    function Assert-Lacks([string]$Needle, [string]$Haystack, [string]$Label) {
        if ($Haystack.Contains($Needle)) { throw "unexpected [$Needle] in $Label" }
    }
    Assert-Has 'set server.private 1' $init 'server.cfg'
    Assert-Has 'set sv_networkScope 1' $init 'server.cfg'
    Assert-Has 'set g_password "GamePass1234567890"' $init 'server.cfg'
    Assert-Has 'set rcon.server.password "AdminPass1234567890"' $init 'server.cfg'
    Assert-Has 'set sv_maxclients 18' $init 'server.cfg'
    Assert-Has 'set g_doWarmup 0' $init 'server.cfg'
    Assert-Has 'set g_warmup 0' $init 'server.cfg'
    Assert-Has 'set g_maxGameClients 0' $init 'server.cfg'
    Assert-Has 'set g_bot_defaultFill 8' $init 'server.cfg'
    Assert-Has 'set g_bot_defaultSkill 6' $init 'server.cfg'
    Assert-Has 'set g_bot_skillset_budgetHumans 54' $init 'server.cfg'
    Assert-Has 'set g_bot_skillset_budgetAliens 68' $init 'server.cfg'
    Assert-Has 'set g_bot_grenade 1' $init 'server.cfg'
    Assert-Has 'set g_bot_firebomb 1' $init 'server.cfg'
    Assert-Has 'set g_bot_flamer 1' $init 'server.cfg'
    Assert-Has 'set g_bot_navgen_onDemand 1' $init 'server.cfg'
    Assert-Has 'preset presets/gameplay/vampire.cfg' $init 'server.cfg'
    Assert-Has 'set g_BPVampire on' $init 'server.cfg'
    Assert-Has 'set g_maxMiners 1' $init 'server.cfg'
    Assert-Has 'set g_BPBudgetPerMiner 0' $init 'server.cfg'
    Assert-Has 'set g_BPInitialBudget 120' $init 'server.cfg'
    Assert-Has 'set g_tacticBehaviors "default, defend, attack, stay_here, follow, build"' $init 'server.cfg'
    Assert-Has 'map plat23' $init 'server.cfg'
    Assert-Has 'bot names humans "Brick" "Beef" "PubCrawl" "LanLord" "Fragbait" "Campfire" "OldSchool" "NightShift"' $mapcfg 'map/default.cfg'
    Assert-Has 'bot names aliens "Skulk" "Fade" "Onos" "HiveMind" "WallWalk" "Gorge" "Lerk" "Shade"' $mapcfg 'map/default.cfg'
    Assert-Has 'bot names clear' $mapcfg 'map/default.cfg'
    Assert-Has 'delay squad1 6s exec squad.cfg' $mapcfg 'map/default.cfg'
    Assert-Has 'bot behavior Brick home_build' $squad 'squad.cfg'
    Assert-Has 'bot behavior Beef home_defend' $squad 'squad.cfg'
    Assert-Has 'bot behavior PubCrawl home_attack' $squad 'squad.cfg'
    Assert-Has 'bot behavior LanLord home_attack' $squad 'squad.cfg'
    Assert-Has 'bot behavior NightShift home_attack' $squad 'squad.cfg'
    Assert-Has 'bot behavior Skulk home_build' $squad 'squad.cfg'
    Assert-Has 'bot behavior Fade home_defend' $squad 'squad.cfg'
    Assert-Has 'bot behavior Shade home_attack' $squad 'squad.cfg'
    Assert-Has 'bot fill 8 humans 6' $rotation 'maprotation'
    Assert-Has 'bot fill 8 aliens 6' $rotation 'maprotation'
    Assert-Lacks 'karith' $rotation 'maprotation without packages'
    Assert-Has 'action say(' $bt 'default.bt'
    Assert-Has 'SAY_TEAM' $bt 'default.bt'
    Assert-Has 'subroutine_fight_or_flight_humans' $bt 'default.bt'
    Assert-Has 'behavior attack' $attack 'home_attack.bt'
    Assert-Has 'behavior chatter' $attack 'home_attack.bt'
    Assert-Has 'bind KP_1 "tactic follow 1"' $orders 'bot-orders.cfg'
    Assert-Has 'bind KP_2 "tactic attack"' $orders 'bot-orders.cfg'
    Assert-Has 'bind KP_4 "tactic build"' $orders 'bot-orders.cfg'
    Assert-Has 'bind KP_6 "rcon listbots"' $orders 'bot-orders.cfg'
    Assert-Has 'bind KP_8 "rcon navgen missing"' $orders 'bot-orders.cfg'
    Assert-Lacks 'set server.private 0' $init 'server.cfg'
    Assert-Lacks '__' $init 'server.cfg'
    Assert-Lacks '__' $rotation 'maprotation'
    Assert-Lacks '__' $mapcfg 'map/default.cfg'

    $pkg = Join-Path $game 'pkg'
    New-Item -ItemType Directory -Force -Path $pkg | Out-Null
    Set-Content -LiteralPath (Join-Path $pkg 'res-tremulous_1.2.3.dpk') -Value 'dep' -Encoding ascii
    Set-Content -LiteralPath (Join-Path $pkg 'map-karith_1.2.2.dpk') -Value 'map' -Encoding ascii
    Set-Content -LiteralPath (Join-Path $pkg 'map-atcshd_1.2.2.dpk') -Value 'map' -Encoding ascii
    Write-UnvRenderedFiles -GameDir $game | Out-Null
    $rotation = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\game\maprotation.cfg'))
    Assert-Has 'karith' $rotation 'community rotation'
    Assert-Has 'atcshd' $rotation 'community rotation'
    Assert-Has 'plat23' $rotation 'community rotation'

    $confPath = Join-Path $tmp 'server.conf'
    $confText = [System.IO.File]::ReadAllText($confPath).Replace('start_map=plat23', 'start_map=random')
    [System.IO.File]::WriteAllText($confPath, $confText)
    $script:ServerConf = @{}
    Read-UnvConfFile -Path $confPath -Target $script:ServerConf
    Write-UnvRenderedFiles -GameDir $game | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\config\server.cfg'))
    $rotation = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\game\maprotation.cfg'))
    if ($init -notmatch '(?m)^map ([A-Za-z0-9_-]+)\r?$') { throw 'random start map line missing' }
    $randomStart = $Matches[1]
    $pool = @('plat23', 'parpax', 'yocto', 'chasm', 'antares', 'vega', 'karith', 'atcshd')
    if ($pool -notcontains $randomStart) { throw "random start map was not in the rotation: $randomStart" }
    if ($rotation -notmatch '(?m)^  ([A-Za-z0-9_-]+)') { throw 'rotation map missing' }
    if ($Matches[1] -ne $randomStart) { throw "rotation did not start on $randomStart" }

    $confText = [System.IO.File]::ReadAllText($confPath).Replace('start_map=random', 'start_map=karith')
    [System.IO.File]::WriteAllText($confPath, $confText)
    $script:ServerConf = @{}
    Read-UnvConfFile -Path $confPath -Target $script:ServerConf
    Write-UnvRenderedFiles -GameDir $game | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\config\server.cfg'))
    $rotation = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\game\maprotation.cfg'))
    Assert-Has 'map karith' $init 'community start map'
    if ($rotation -notmatch '(?m)^  karith\b') { throw 'community start map did not lead the rotation' }

    Write-UnvRenderedFiles -GameDir $game -StartMap 'vega' | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\config\server.cfg'))
    Assert-Has 'map vega' $init 'cli start map'
    $confText = [System.IO.File]::ReadAllText($confPath).Replace('start_map=karith', 'start_map=plat23')
    [System.IO.File]::WriteAllText($confPath, $confText)
    $script:ServerConf = @{}
    Read-UnvConfFile -Path $confPath -Target $script:ServerConf

    $confPath = Join-Path $tmp 'server.conf'
    $confText = [System.IO.File]::ReadAllText($confPath).Replace('advertise=false', 'advertise=true')
    [System.IO.File]::WriteAllText($confPath, $confText)
    $script:ServerConf = @{}
    Read-UnvConfFile -Path $confPath -Target $script:ServerConf
    Write-UnvRenderedFiles -GameDir $game | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\config\server.cfg'))
    Assert-Has 'set server.private 0' $init 'advertised server.cfg'
    Assert-Has 'set sv_networkScope 2' $init 'advertised server.cfg'

    $confText = [System.IO.File]::ReadAllText($confPath).Replace('advertise=true', 'advertise=false')
    $confText = $confText.Replace('gameplay_mode=vampire', 'gameplay_mode=mining')
    $confText = $confText.Replace('bot_squad_mode=mixed', 'bot_squad_mode=uniform')
    $confText = $confText.Replace('community_maps=true', 'community_maps=false')
    [System.IO.File]::WriteAllText($confPath, $confText)
    $script:ServerConf = @{}
    Read-UnvConfFile -Path $confPath -Target $script:ServerConf
    Write-UnvRenderedFiles -GameDir $game | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\config\server.cfg'))
    $rotation = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\game\maprotation.cfg'))
    $mapcfg = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\config\map\default.cfg'))
    $squad = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\config\squad.cfg'))
    Assert-Has 'preset presets/gameplay/mining.cfg' $init 'mining server.cfg'
    Assert-Has 'set g_BPVampire off' $init 'mining server.cfg'
    Assert-Has 'set g_maxMiners -1' $init 'mining server.cfg'
    Assert-Has 'set g_BPBudgetPerMiner 50' $init 'mining server.cfg'
    Assert-Has 'set g_BPInitialBudget 80' $init 'mining server.cfg'
    Assert-Lacks 'karith' $rotation 'community_maps=false'
    Assert-Has 'bot names humans "Brick" "Beef" "PubCrawl" "LanLord" "Fragbait"' $mapcfg 'uniform names'
    Assert-Lacks 'delay squad1' $mapcfg 'uniform map config'
    Assert-Has 'bot_squad_mode=uniform' $squad 'uniform squad.cfg'
    Assert-Lacks 'bot behavior Brick' $squad 'uniform squad.cfg'

    $bad = [regex]::Replace($confText, '(?m)^maps=.*$', 'maps=plat23,bad map')
    [System.IO.File]::WriteAllText($confPath, $bad)
    $script:ServerConf = @{}
    Read-UnvConfFile -Path $confPath -Target $script:ServerConf
    $threw = $false
    try { Test-UnvServerConf } catch { $threw = $true }
    if (-not $threw) { throw 'bad map was accepted' }

    $badMode = $confText.Replace('gameplay_mode=mining', 'gameplay_mode=classic')
    [System.IO.File]::WriteAllText($confPath, $badMode)
    $script:ServerConf = @{}
    Read-UnvConfFile -Path $confPath -Target $script:ServerConf
    $threw = $false
    try { Test-UnvServerConf } catch { $threw = $true }
    if (-not $threw) { throw 'bad gameplay_mode was accepted' }
    Write-Host 'render checks passed'
}
finally {
    Remove-Item Env:UNV_CONFIG_DIR -ErrorAction SilentlyContinue
    Remove-Item Env:UNV_PROJECT_ROOT -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
