# Render the dedicated-server files and check the private-server defaults.
Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'windows\lib\Common.ps1')

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("et-test-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
try {
    $env:ET_CONFIG_DIR = $tmp
    $env:ET_PROJECT_ROOT = $root
    Copy-Item -LiteralPath (Join-Path $root 'config\server.conf') -Destination (Join-Path $tmp 'server.conf')
    Copy-Item -LiteralPath (Join-Path $root 'config\home-server.cfg.template') -Destination (Join-Path $tmp 'home-server.cfg.template')
    Copy-Item -LiteralPath (Join-Path $root 'config\omni-bot.cfg.template') -Destination (Join-Path $tmp 'omni-bot.cfg.template')
    Copy-Item -LiteralPath (Join-Path $root 'config\et_botnames_ext.gm.template') -Destination (Join-Path $tmp 'et_botnames_ext.gm.template')
    Copy-Item -LiteralPath (Join-Path $root 'config\et_autoexec_user.gm.template') -Destination (Join-Path $tmp 'et_autoexec_user.gm.template')
    $envLines = @(
        'ET_INSTALL=/tmp/et-test'
        'ADMIN_PASSWORD=AdminPass1234567890'
        'GAME_PASSWORD=GamePass1234567890'
        'PASSWORDS_SHOWN=1'
    )
    Set-Content -LiteralPath (Join-Path $tmp 'local.env') -Value $envLines -Encoding ascii

    $script:ServerConf = @{}
    $script:LocalConf = @{}
    $pinned = [System.IO.File]::ReadAllText((Join-Path $tmp 'server.conf')).Replace('start_map=random', 'start_map=oasis')
    [System.IO.File]::WriteAllText((Join-Path $tmp 'server.conf'), $pinned)
    Read-EtConfFile -Path (Join-Path $tmp 'server.conf') -Target $script:ServerConf
    Read-EtConfFile -Path (Join-Path $tmp 'local.env') -Target $script:LocalConf
    $game = Join-Path $tmp 'game'
    Write-EtRenderedFiles -GameDir $game | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'etmain\home-server.cfg'))
    $omni = [System.IO.File]::ReadAllText((Join-Path $game 'legacy\omni-bot\et\user\omni-bot.cfg'))

    function Assert-Has([string]$Needle, [string]$Haystack, [string]$Label) {
        if (-not $Haystack.Contains($Needle)) { throw "missing [$Needle] in $Label" }
    }
    function Assert-Lacks([string]$Needle, [string]$Haystack, [string]$Label) {
        if ($Haystack.Contains($Needle)) { throw "unexpected [$Needle] in $Label" }
    }
    Assert-Has 'set sv_advert "0"' $init 'home-server'
    Assert-Has 'set dedicated "1"' $init 'home-server'
    Assert-Has 'set sv_master1 ""' $init 'home-server'
    Assert-Has 'set g_password "GamePass1234567890"' $init 'home-server'
    Assert-Has 'set rconpassword "AdminPass1234567890"' $init 'home-server'
    Assert-Has 'set sv_maxclients "20"' $init 'home-server'
    Assert-Has 'set g_doWarmup "0"' $init 'home-server'
    Assert-Has 'set g_warmup "0"' $init 'home-server'
    Assert-Has 'set match_minplayers "0"' $init 'home-server'
    Assert-Has 'set g_minGameClients "0"' $init 'home-server'
    Assert-Has 'set omnibot_flags "0"' $init 'home-server'
    Assert-Has 'bot maxbots 18' $init 'home-server'
    Assert-Has 'bot difficulty 4' $init 'home-server'
    Assert-Has 'map oasis' $init 'home-server'
    Assert-Lacks 'set sv_advert "1"' $init 'home-server'
    Assert-Lacks '__' $init 'home-server'
    Assert-Lacks '__' $omni 'omni-bot'
    Assert-Has 'MaxBots                        = 18' $omni 'omni-bot'
    Assert-Has 'MinBots                        = -1' $omni 'omni-bot'
    Assert-Has 'CountSpectators                = 0' $omni 'omni-bot'
    Assert-Has 'SleepBots                      = 0' $omni 'omni-bot'
    $names = [System.IO.File]::ReadAllText((Join-Path $game 'legacy\omni-bot\et\scripts\et_botnames_ext.gm'))
    $userGm = [System.IO.File]::ReadAllText((Join-Path $game 'legacy\omni-bot\et\scripts\et_autoexec_user.gm'))
    Assert-Has 'AxisBots["Panzerfaust"]' $names 'bot names'
    Assert-Has 'global MAP_TALK = true;' $userGm 'autoexec user'

    $confPath = Join-Path $tmp 'server.conf'
    $confText = [System.IO.File]::ReadAllText($confPath).Replace('advertise=false', 'advertise=true')
    [System.IO.File]::WriteAllText($confPath, $confText)
    $script:ServerConf = @{}
    Read-EtConfFile -Path $confPath -Target $script:ServerConf
    Write-EtRenderedFiles -GameDir $game | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'etmain\home-server.cfg'))
    Assert-Has 'set sv_advert "1"' $init 'advertised home-server'
    Assert-Has 'set dedicated "2"' $init 'advertised home-server'

    $bad = [regex]::Replace($confText, '(?m)^maps=.*$', 'maps=oasis,bad map')
    [System.IO.File]::WriteAllText($confPath, $bad)
    $script:ServerConf = @{}
    Read-EtConfFile -Path $confPath -Target $script:ServerConf
    $threw = $false
    try { Test-EtServerConf } catch { $threw = $true }
    if (-not $threw) { throw 'bad map was accepted' }

    $script:ServerConf['maps'] = 'oasis,battery,goldrush,radar,railgun,fueldump'
    $script:ServerConf['start_map'] = 'random'
    Write-EtRenderedFiles -GameDir $game | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'etmain\home-server.cfg'))
    if ($init -notmatch 'set d1 "set g_gametype 2 ; map ([A-Za-z0-9_-]+) ;') { throw 'd1 missing' }
    $pool = @('oasis', 'battery', 'goldrush', 'radar', 'railgun', 'fueldump')
    if ($pool -notcontains $Matches[1]) { throw "random start map was not in maps: $($Matches[1])" }

    $script:ServerConf['start_map'] = 'radar'
    Write-EtRenderedFiles -GameDir $game | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'etmain\home-server.cfg'))
    if ($init -notmatch 'set d1 "set g_gametype 2 ; map radar ;') { throw 'start_map override failed' }

    Write-EtRenderedFiles -GameDir $game -StartMap 'fueldump' | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'etmain\home-server.cfg'))
    if ($init -notmatch 'set d1 "set g_gametype 2 ; map fueldump ;') { throw 'cli map override failed' }
    Write-Host 'render checks passed'
}
finally {
    Remove-Item Env:ET_CONFIG_DIR -ErrorAction SilentlyContinue
    Remove-Item Env:ET_PROJECT_ROOT -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
