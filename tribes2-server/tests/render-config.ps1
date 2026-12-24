# Render the dedicated-server scripts and check the private-server defaults.
Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'windows\lib\Common.ps1')

if ((Get-T2PatchChoice) -ne 'preview') { throw 'default patch should be preview' }
$env:T2_PATCH = 'stable'
if ((Get-T2PatchChoice) -ne 'rc2a') { throw 'stable should select rc2a' }
$env:T2_PATCH = 'rc2a'
$rc = Get-T2PatchSpec
if ($rc.Id -ne 'rc2a' -or $rc.Sha256 -ne $script:T2Rc2aSha256) { throw 'rc2a spec mismatch' }
$env:T2_PATCH = 'preview'
$preview = Get-T2PatchSpec
if ($preview.Id -ne '20250922') { throw 'preview spec mismatch' }
Remove-Item Env:T2_PATCH
if ((Get-T2BotDifficulty 0) -ne '0.00') { throw 'skill 0' }
if ((Get-T2BotDifficulty 4) -ne '0.57') { throw "skill 4 was $(Get-T2BotDifficulty 4)" }
if ((Get-T2BotDifficulty 7) -ne '0.99') { throw 'skill 7' }

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("t2-render-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
try {
    $env:T2_PROJECT_ROOT = $root
    $env:T2_CONFIG_DIR = $tmp
    Copy-Item (Join-Path $root 'config\server.conf') (Join-Path $tmp 'server.conf')
    @(
        'T2_INSTALL=C:\Tribes2\GameData'
        'T2_PATCH=preview'
        'ADMIN_PASSWORD=AdminPass1234567890'
        'GAME_PASSWORD=GamePass1234567890'
        'PASSWORDS_SHOWN=1'
    ) | Set-Content -LiteralPath (Join-Path $tmp 'local.env') -Encoding ascii
    Read-T2ConfFile -Path (Join-Path $tmp 'server.conf') -Target $script:ServerConf
    Read-T2ConfFile -Path (Join-Path $tmp 'local.env') -Target $script:LocalConf
    $game = Join-Path $tmp 'GameData'
    $map = Write-T2RenderedFiles -GameDir $game
    if ($map -ne 'Katabatic_AIV') { throw "unexpected start map: $map" }
    $prefs = Get-Content -Raw -LiteralPath (Join-Path $game 'advbasebots\prefs\ServerPrefs.cs')
    $auto = Get-Content -Raw -LiteralPath (Join-Path $game 'advbasebots\scripts\autoexec\zz-home-server.cs')
    foreach ($needle in @(
            '$Host::GameName = "Home CTF";'
            '$Host::Port = 28000;'
            '$Host::MaxPlayers = 24;'
            '$Host::BotCount = 20;'
            '$Host::BotsEnabled = 1;'
            '$Host::TournamentMode = 0;'
            '$Host::MinBotDifficulty = 0.42;'
            '$Host::MaxBotDifficulty = 0.85;'
            '$Host::Password = "GamePass1234567890";'
            '$Host::AdminPassword = "AdminPass1234567890";'
            '$Host::allowAdminPlayerVotes = 0;'
            '$Host::TN::master = "master.invalid";'
            '$Host::TN::beat = 1440;'
            '$playingOnline = false;'
            '$HomeServer::Map[0] = "Katabatic_AIV";'
            '$HomeServer::Map[3] = "Minotaur_AI";'
            '$BotProfile[0, name] = "Storm";'
            'function StartHeartbeat()'
            'function HomeServerChatter()'
            'addTaggedString(%msg)'
            'serverCmdCannedChat(%bot, %tag, true)'
            'stopHeartbeat();'
            'not registering with the TribesNEXT master'
        )) {
        if ($prefs.Contains($needle) -eq $false -and $auto.Contains($needle) -eq $false) {
            throw "missing $needle"
        }
    }
    foreach ($banned in @('telnetsetparameters', 'TelnetPort', 'TelnetPassword', '$Host::Telnet', 'isFunction(')) {
        if ($prefs.Contains($banned) -or $auto.Contains($banned)) { throw "$banned leaked into a generated script" }
    }
    if ($prefs.Contains('__') -or $auto.Contains('__')) { throw 'unfilled placeholder' }
    $launch = Get-T2LaunchArgs
    if ($launch -ne '-dedicated -mod advbasebots -mission Katabatic_AIV CTF -bot 20') {
        throw "unexpected launch: $launch"
    }
    if ($launch.Contains('-online') -or $launch.Contains('telnet') -or $launch.Contains('-nologin')) {
        throw "private launch has a public or admin flag: $launch"
    }

    $script:ServerConf['advertise'] = 'true'
    Write-T2RenderedFiles -GameDir $game | Out-Null
    $prefs = Get-Content -Raw -LiteralPath (Join-Path $game 'advbasebots\prefs\ServerPrefs.cs')
    $auto = Get-Content -Raw -LiteralPath (Join-Path $game 'advbasebots\scripts\autoexec\zz-home-server.cs')
    if ($prefs.Contains('$Host::TN::master = "master.tribesnext.com";') -eq $false) { throw 'public master missing' }
    if ($auto.Contains('$HomeServer::Advertise = true;') -eq $false) { throw 'advertise flag missing' }
    $launch = Get-T2LaunchArgs
    if ($launch -ne '-online -dedicated -mod advbasebots -mission Katabatic_AIV CTF -bot 20') {
        throw "unexpected public launch: $launch"
    }
    if ($prefs.Contains('__') -or $auto.Contains('__')) { throw 'unfilled placeholder' }

    $autoDir = Join-Path $game 'advbasebots\scripts\autoexec'
    $staleCs = Join-Path $autoDir 'zz-join-local.cs'
    $staleDso = Join-Path $autoDir 'zz-join-local.cs.dso'
    Set-Content -LiteralPath $staleCs -Value 'stale join script' -Encoding ascii
    Set-Content -LiteralPath $staleDso -Value 'stale compiled join script' -Encoding ascii
    $baseAuto = Join-Path $game 'base\scripts\autoexec'
    New-Item -ItemType Directory -Force -Path $baseAuto | Out-Null
    Set-Content -LiteralPath (Join-Path $baseAuto 'zz-join-local.cs.dso') -Value 'stale base compiled join script' -Encoding ascii
    Remove-T2JoinScript -GameDir $game
    if (Test-Path -LiteralPath $staleCs) { throw 'leftover zz-join-local.cs was not removed' }
    if (Test-Path -LiteralPath $staleDso) { throw 'leftover zz-join-local.cs.dso was not removed' }
    if (Test-Path -LiteralPath (Join-Path $baseAuto 'zz-join-local.cs.dso')) { throw 'leftover base zz-join-local.cs.dso was not removed' }

    $joinArgs = @(Get-T2JoinArgs)
    $joinLine = $joinArgs -join ' '
    if ($joinLine -ne '-w -nologin -mod advbasebots -connect 127.0.0.1:28000 -password GamePass1234567890') {
        throw "unexpected join launch: $joinLine"
    }
    if ($joinArgs -contains '-dedicated') { throw 'join launch included -dedicated' }

    $savedPass = Get-T2LocalValue 'GAME_PASSWORD'
    $script:LocalConf['GAME_PASSWORD'] = ''
    $joinArgs = @(Get-T2JoinArgs)
    $joinLine = $joinArgs -join ' '
    if ($joinLine -ne '-w -nologin -mod advbasebots -connect 127.0.0.1:28000') {
        throw "empty password still changed the join launch: $joinLine"
    }
    $script:LocalConf['GAME_PASSWORD'] = $savedPass

    Set-Content -LiteralPath $staleCs -Value 'stale join script' -Encoding ascii
    Set-Content -LiteralPath $staleDso -Value 'stale compiled join script' -Encoding ascii
    Write-T2RenderedFiles -GameDir $game | Out-Null
    if (Test-Path -LiteralPath $staleCs) { throw 'render left zz-join-local.cs behind' }
    if (Test-Path -LiteralPath $staleDso) { throw 'render left zz-join-local.cs.dso behind' }

    $script:ServerConf['advertise'] = 'false'
    $script:ServerConf['max_players'] = '20'
    $failed = $false
    try { Test-T2ServerConf } catch { $failed = $true }
    if (-not $failed) { throw 'max_players equal to bot_count was accepted' }

    $layout = Get-T2WiseLayout
    if ($layout['tribes2.exe'] -ne 'Tribes2.exe') { throw 'layout missing Tribes2.exe' }
    if ($layout['base.vl2'] -ne 'base/base.vl2') { throw 'layout missing base.vl2' }
    if (-not $preview.Name) { throw 'patch spec has no file name' }

    Write-Host 'render-config.ps1: ok'
}
finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force
}
