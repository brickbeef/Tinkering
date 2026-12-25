# Render the shared ini and check the private-server defaults, without a game install.
Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'windows\lib\Common.ps1')

$blank = [pscustomobject]@{}
if ($null -ne (Get-U4PropertyValue $blank 'name')) { throw 'a missing property should be null' }
if ($null -ne (Get-U4PropertyValue $null 'digest')) { throw 'a null object should be null' }
$named = [pscustomobject]@{ name = '3374-rc3' }
if ((Get-U4PropertyValue $named 'name') -ne '3374-rc3') { throw 'property value was not read' }

$fixture = Get-Content -Raw -LiteralPath (Join-Path $root 'tests\fixtures\releases.json')
$env:UT2004_RELEASES_JSON = $fixture
$patch = Get-U4StablePatch -OperatingSystem windows
if ($patch.Tag -ne '3374-rc3') { throw "expected 3374-rc3, got $($patch.Tag)" }
if ($patch.Name -notlike '*Windows*') { throw 'picked the wrong Windows archive' }
if ($patch.Sha256 -ne '16bd65fcf736163e1f00fbb9404a492489bea6869d87496dcd15c2fed4d96dd2') {
    throw "unexpected digest $($patch.Sha256)"
}

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("ut2004-render-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
try {
    $env:UT2004_PROJECT_ROOT = $root
    $env:UT2004_CONFIG_DIR = $tmp
    $env:HOME = $tmp
    $env:USERPROFILE = $tmp
    Copy-Item (Join-Path $root 'config\server.conf') (Join-Path $tmp 'server.conf')
    $pinned = [System.IO.File]::ReadAllText((Join-Path $tmp 'server.conf')).Replace('start_map=random', 'start_map=ONS-Torlan')
    [System.IO.File]::WriteAllText((Join-Path $tmp 'server.conf'), $pinned)
    Copy-Item (Join-Path $root 'config\HomeServer.ini.template') (Join-Path $tmp 'HomeServer.ini.template')
    Copy-Item (Join-Path $root 'config\HomeUser.ini.template') (Join-Path $tmp 'HomeUser.ini.template')
    @(
        'UT_INSTALL=C:\UT2004'
        'ADMIN_PASSWORD=AdminPass1234567890'
        'GAME_PASSWORD=GamePass1234567890'
        'PASSWORDS_SHOWN=1'
    ) | Set-Content -LiteralPath (Join-Path $tmp 'local.env') -Encoding ascii
    Read-U4ConfFile -Path (Join-Path $tmp 'server.conf') -Target $script:ServerConf
    Read-U4ConfFile -Path (Join-Path $tmp 'local.env') -Target $script:LocalConf
    $sys = Join-Path $tmp 'System'
    $map = Write-U4RenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient'
    if ($map -ne 'ONS-Torlan') { throw "unexpected start map: $map" }
    $ini = Get-Content -Raw -LiteralPath (Join-Path $sys 'HomeServer.ini')
    $user = Get-Content -Raw -LiteralPath (Join-Path $sys 'HomeUser.ini')
    foreach ($needle in @(
            'DoUplink=False'
            'UplinkToGamespy=False'
            'bEnabled=False'
            'ListenPort=8080'
            'MinPlayers=16'
            'MaxPlayers=18'
            'MaxSpectators=2'
            'bPlayersMustBeReady=False'
            'GameDifficulty=4'
            'Characters="Gorge"'
            'Characters="Malcolm"'
            'Characters="Frostbite"'
            'Characters="Outlaw"'
            '[XGame.TeamRedConfigured]'
            '[XGame.TeamBlueConfigured]'
            '[XGame.DMRosterConfigured]'
            'DefaultServerGame=Onslaught.ONSOnslaughtGame'
            'Maps=ONS-Torlan?LinkSetup=Default'
            'AdminName=Admin'
            'AdminPassword=AdminPass1234567890'
            'GamePassword=GamePass1234567890'
            'ut2004master.333networks.com'
            'ServerActors=IpDrv.MasterServerLauncher'
            'ViewportManager=WinDrv.WindowsClient'
            'bEnableVoiceChat=True'
            'bAllowTaunts=True'
        )) {
        if ($ini.Contains($needle) -eq $false) { throw "missing $needle" }
    }
    if ($ini.Contains('ServerActors=UWeb.WebServer')) { throw 'web admin actor should be omitted' }
    if ($ini -match '__[A-Z0-9_]+__') { throw 'unfilled placeholder' }
    if ($user.Contains('bAutoTaunt=True') -eq $false) { throw 'auto-taunt missing' }
    if ($user.Contains('bNoVoiceTaunts=False') -eq $false) { throw 'voice taunts stayed off' }
    if ($user.Contains('bNoVoiceMessages=False') -eq $false) { throw 'voice messages stayed off' }
    if ($user.Contains('GameDifficulty=4') -eq $false) { throw 'user skill was not 4' }
    if ($ini.Contains('Private match. Bots fill in until friends arrive.') -eq $false) { throw 'default motd missing' }
    if ($ini.Contains('ArenaWeaponClassName=XWeapons.Minigun') -eq $false) { throw 'arena weapon default missing' }
    if ($ini.Contains('ServerActors=SmarterBots.SmarterBots')) { throw 'smarter bots actor should stay off until the package is installed' }
    $url = Get-U4ServerUrl $map
    if ($url.Contains('QuickStart=True') -eq $false -or $url.Contains('NumBots=16') -eq $false) {
        throw "server url missing bot options: $url"
    }
    if ($url.Contains('RedTeam=XGame.TeamRedConfigured') -eq $false -or $url.Contains('BlueTeam=XGame.TeamBlueConfigured') -eq $false -or $url.Contains('DMTeam=XGame.DMRosterConfigured') -eq $false) {
        throw "server url missing configured roster: $url"
    }
    if ($url.Contains('GameDifficulty=4') -eq $false) { throw "server url skill was not 4: $url" }

    $voiceIni = Join-Path $sys 'User.ini'
    Set-Content -LiteralPath $voiceIni -Value @"
[Engine.PlayerController]
bNoVoiceMessages=True
bNoVoiceTaunts=True
bNoAutoTaunts=True
bAutoTaunt=False
bNoMatureLanguage=True
"@ -Encoding ascii
    Enable-U4ClientVoice -SystemDir $sys
    $patched = Get-Content -Raw -LiteralPath $voiceIni
    if ($patched.Contains('bNoVoiceTaunts=False') -eq $false) { throw 'join did not unmute voice taunts' }
    if ($patched.Contains('bAutoTaunt=True') -eq $false) { throw 'join did not enable auto taunt' }
    if (-not (Test-Path -LiteralPath ($voiceIni + '.ut2004-server.bak'))) { throw 'User.ini backup was not created' }

    Set-Content -LiteralPath (Join-Path $sys 'SmarterBots.u') -Value 'mock' -Encoding ascii
    Write-U4RenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient' | Out-Null
    $ini = Get-Content -Raw -LiteralPath (Join-Path $sys 'HomeServer.ini')
    if ($ini.Contains('ServerActors=SmarterBots.SmarterBots') -eq $false) { throw 'smarter bots actor missing after install' }

    $script:ServerConf['advertise'] = 'true'
    $script:ServerConf['web_admin'] = 'true'
    $script:ServerConf['game_type'] = 'ctf'
    $script:ServerConf['start_map'] = 'CTF-FaceClassic'
    Write-U4RenderedFiles -SystemDir $sys | Out-Null
    $ini = Get-Content -Raw -LiteralPath (Join-Path $sys 'HomeServer.ini')
    if ($ini.Contains('DoUplink=True') -eq $false) { throw 'advertise did not enable uplink' }
    if ($ini.Contains('bEnabled=True') -eq $false) { throw 'web admin stayed off' }
    if ($ini.Contains('ServerActors=UWeb.WebServer') -eq $false) { throw 'web admin actor missing' }
    if ($ini.Contains('DefaultServerGame=XGame.xCTFGame') -eq $false) { throw 'ctf game type missing' }
    if ($ini.Contains('Maps=CTF-FaceClassic') -eq $false) { throw 'ctf rotation missing' }
    if ($ini.Contains('GoalScore=3') -eq $false) { throw 'ctf goal score missing' }

    $script:ServerConf['game_type'] = 'not-a-mode'
    $threw = $false
    try { Test-U4ServerConf } catch { $threw = $true }
    if (-not $threw) { throw 'bad game_type was accepted' }

    $script:ServerConf['game_type'] = 'invasion'
    $script:ServerConf['preset'] = ''
    $script:ServerConf['maps'] = ''
    $script:ServerConf['start_map'] = 'DM-Deck17'
    $script:ServerConf['mutators'] = ''
    $script:ServerConf['invasion_profile'] = 'stock'
    $script:U4CliPreset = ''
    $map = Write-U4RenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient'
    if ($map -ne 'DM-Deck17') { throw "unexpected invasion start map: $map" }
    $ini = Get-Content -Raw -LiteralPath (Join-Path $sys 'HomeServer.ini')
    if ($ini.Contains('DefaultServerGame=SkaarjPack.Invasion') -eq $false) { throw 'invasion game type missing' }
    if ($ini.Contains('Maps=DM-Deck17') -eq $false) { throw 'invasion rotation missing' }
    if ($ini.Contains('WaveMaxMonsters=16') -eq $false) { throw 'stock invasion waves missing' }
    $url = Get-U4ServerUrl $map
    if ($url.Contains('game=SkaarjPack.Invasion') -eq $false) { throw "invasion url missing game class: $url" }

    $script:ServerConf['preset'] = 'space-hulk-invasion'
    $script:ServerConf['game_type'] = 'onslaught'
    $script:ServerConf['maps'] = ''
    $script:ServerConf['min_players'] = '16'
    $script:ServerConf['max_players'] = '18'
    $script:ServerConf['bot_skill'] = '4'
    $script:ServerConf['time_limit'] = '20'
    $script:ServerConf['server_name'] = 'Home UT2004'
    $script:ServerConf['mutators'] = ''
    $script:ServerConf['start_map'] = 'DM-Corrugation'
    $map = Write-U4RenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient'
    if ($map -ne 'DM-Corrugation') { throw "unexpected space hulk invasion map: $map" }
    $ini = Get-Content -Raw -LiteralPath (Join-Path $sys 'HomeServer.ini')
    foreach ($needle in @(
            'DefaultServerGame=SkaarjPack.Invasion'
            'Maps=DM-Corrugation'
            'Maps=DM-Deck17'
            'WaveMaxMonsters=32'
            'WaveMaxMonsters=24'
            'MinPlayers=8'
            'MaxPlayers=10'
            'GameDifficulty=5'
            'ServerName=Space Hulk Invasion'
            'Characters="Malcolm"'
            'Characters="Riker"'
            'Space Hulk Invasion. Hold the corridors.'
        )) {
        if ($ini.Contains($needle) -eq $false) { throw "space hulk invasion missing $needle" }
    }
    $url = Get-U4ServerUrl $map
    if ($url.Contains('mutator=XWeapons.MutArena,UnrealGame.MutBerserk,XWeapons.MutNoSuperWeapon') -eq $false) {
        throw "space hulk invasion url missing mutators: $url"
    }
    if ($url.Contains('NumBots=8') -eq $false -or $url.Contains('GameDifficulty=5') -eq $false) {
        throw "space hulk invasion url missing squad options: $url"
    }

    $script:ServerConf['preset'] = 'space-hulk-assault'
    $script:ServerConf['maps'] = ''
    $script:ServerConf['min_players'] = '16'
    $script:ServerConf['max_players'] = '18'
    $script:ServerConf['bot_skill'] = '4'
    $script:ServerConf['mutators'] = ''
    $script:ServerConf['server_name'] = 'Home UT2004'
    $script:ServerConf['start_map'] = 'AS-MotherShip'
    $map = Write-U4RenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient'
    if ($map -ne 'AS-MotherShip') { throw "unexpected space hulk assault map: $map" }
    $ini = Get-Content -Raw -LiteralPath (Join-Path $sys 'HomeServer.ini')
    foreach ($needle in @(
            'DefaultServerGame=UT2k4Assault.ASGameInfo'
            'Maps=AS-MotherShip'
            'Maps=AS-RobotFactory'
            'Maps=AS-Convoy'
            'Maps=AS-FallenCity'
            'RoundTimeLimit=15'
            'ReinforcementsFreq=8'
            'MinPlayers=12'
            'ServerName=Space Hulk Assault'
        )) {
        if ($ini.Contains($needle) -eq $false) { throw "space hulk assault missing $needle" }
    }
    $url = Get-U4ServerUrl $map
    if ($url.Contains('mutator=UnrealGame.MutBerserk,XWeapons.MutNoSuperWeapon') -eq $false) {
        throw "space hulk assault url missing mutators: $url"
    }
    if ($url.Contains('MutArena')) { throw "space hulk assault should not load Arena: $url" }

    $script:ServerConf['preset'] = 'not-a-preset'
    $threw = $false
    try { Test-U4ServerConf } catch { $threw = $true }
    if (-not $threw) { throw 'bad preset was accepted' }

    $script:U4CliPreset = 'space-hulk-invasion'
    $script:ServerConf['preset'] = ''
    $script:ServerConf['maps'] = ''
    $script:ServerConf['min_players'] = '16'
    $script:ServerConf['max_players'] = '18'
    $script:ServerConf['bot_skill'] = '4'
    $script:ServerConf['mutators'] = ''
    $script:ServerConf['start_map'] = 'DM-Deck17'
    Write-U4RenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient' | Out-Null
    $ini = Get-Content -Raw -LiteralPath (Join-Path $sys 'HomeServer.ini')
    if ($ini.Contains('DefaultServerGame=SkaarjPack.Invasion') -eq $false) { throw 'cli preset did not select invasion' }
    if ($ini.Contains('WaveMaxMonsters=32') -eq $false) { throw 'cli preset did not apply horde waves' }
    $script:U4CliPreset = ''

    $script:ServerConf['preset'] = ''
    $script:ServerConf['game_type'] = 'onslaught'
    $script:ServerConf['maps'] = ''
    $script:ServerConf['min_players'] = '16'
    $script:ServerConf['max_players'] = '18'
    $script:ServerConf['bot_skill'] = '4'
    $script:ServerConf['mutators'] = ''
    $script:ServerConf['invasion_profile'] = 'stock'
    $script:ServerConf['server_name'] = 'Home UT2004'
    $script:ServerConf['start_map'] = 'random'
    $map = Write-U4RenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient'
    $pool = @((Get-U4MapList (Get-U4DefaultMaps 'onslaught')))
    if ($pool -notcontains $map) { throw "random start map was not in the onslaught rotation: $map" }
    $ini = Get-Content -Raw -LiteralPath (Join-Path $sys 'HomeServer.ini')
    if ($ini.Contains("Map=$map.ut2") -eq $false) { throw "ini did not start on $map" }

    $script:ServerConf['start_map'] = 'ONS-Dria'
    $map = Write-U4RenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient'
    if ($map -ne 'ONS-Dria') { throw "start_map override failed: $map" }

    $map = Write-U4RenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient' -StartMap 'ONS-Crossfire'
    if ($map -ne 'ONS-Crossfire') { throw "cli map override failed: $map" }
    Write-Host 'render-config.ps1: ok'
}
finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force
    Remove-Item Env:UT2004_RELEASES_JSON -ErrorAction SilentlyContinue
    Remove-Item Env:UT2004_PROJECT_ROOT -ErrorAction SilentlyContinue
    Remove-Item Env:UT2004_CONFIG_DIR -ErrorAction SilentlyContinue
}
