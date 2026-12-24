# Render the shared ini and check the v469 settings, without a game install.
Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'windows\lib\Common.ps1')

$blank = [pscustomobject]@{}
if ($null -ne (Get-UTPropertyValue $blank 'name')) { throw 'a missing property should be null' }
if ($null -ne (Get-UTPropertyValue $null 'digest')) { throw 'a null object should be null' }
$named = [pscustomobject]@{ name = 'v469e' }
if ((Get-UTPropertyValue $named 'name') -ne 'v469e') { throw 'property value was not read' }

$fixture = Get-Content -Raw -LiteralPath (Join-Path $root 'tests\fixtures\releases.json')
$env:UT_RELEASES_JSON = $fixture
$patch = Get-UTStablePatch -OperatingSystem windows
if ($patch.Tag -ne 'v469e') { throw "expected v469e, got $($patch.Tag)" }
if ($patch.Name -like '*XP*') { throw 'picked the XP archive' }
if ($patch.Sha256 -ne '8c94eb7e990f5480b1fb7bcb1bd15c2512da134dbf01bfa16e7f99f0a8a0ee86') {
    throw "unexpected digest $($patch.Sha256)"
}

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("ut99-render-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
try {
    $env:UT_PROJECT_ROOT = $root
    $env:UT_CONFIG_DIR = $tmp
    Copy-Item (Join-Path $root 'config\server.conf') (Join-Path $tmp 'server.conf')
    $pinned = [System.IO.File]::ReadAllText((Join-Path $tmp 'server.conf')).Replace('start_map=random', 'start_map=DM-Deck16][')
    [System.IO.File]::WriteAllText((Join-Path $tmp 'server.conf'), $pinned)
    @(
        'UT_INSTALL=C:\UT'
        'ADMIN_PASSWORD=AdminPass1234567890'
        'GAME_PASSWORD=GamePass1234567890'
        'WEB_ADMIN_USERNAME=utadmin'
        'PASSWORDS_SHOWN=1'
    ) | Set-Content -LiteralPath (Join-Path $tmp 'local.env') -Encoding ascii
    Read-UTConfFile -Path (Join-Path $tmp 'server.conf') -Target $script:ServerConf
    Read-UTConfFile -Path (Join-Path $tmp 'local.env') -Target $script:LocalConf
    $sys = Join-Path $tmp 'System'
    $map = Write-UTRenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient'
    if ($map -ne 'DM-Deck16][') { throw "unexpected start map: $map" }
    $ini = Get-Content -Raw -LiteralPath (Join-Path $sys 'TDMServer.ini')
    $user = Get-Content -Raw -LiteralPath (Join-Path $sys 'TDMUser.ini')
    foreach ($needle in @(
            'DoUplink=False'
            'bEnabled=False'
            'ListenPort=8080'
            'MinPlayers=16'
            'MaxPlayers=18'
            'MaxSpectators=2'
            'bTournament=False'
            'bRequireReady=False'
            'bPlayersMustBeReady=False'
            'bBalanceTeams=True'
            'bPlayersBalanceTeams=True'
            'MapListType=Botpack.TDMmaplist'
            'Maps[0]=DM-Deck16][.unr'
            'AdminPassword=AdminPass1234567890'
            'GamePassword=GamePass1234567890'
            'AdminUsername=utadmin'
            'UseNetMovingBrushTracker=True'
            'bLocalLog=False'
            'master.333networks.com'
            'master.oldunreal.com'
            'ViewportManager=WinDrv.WindowsClient'
            'DefaultServerGame=Botpack.TeamGamePlus'
        )) {
        if ($ini.Contains($needle) -eq $false) { throw "missing $needle" }
    }
    if ($ini.Contains('ServerActors=UWeb.WebServer')) { throw 'web admin actor should be omitted' }
    if ($ini.Contains('__')) { throw 'unfilled placeholder' }
    if ($user.Contains('Difficulty=4') -eq $false) { throw 'bot skill missing' }
    if ($user.Contains('BotNames[0]=Loque') -eq $false) { throw 'bot roster missing' }
    if ($user.Contains('bAutoTaunt=True') -eq $false) { throw 'bot taunts missing' }

    $script:ServerConf['advertise'] = 'true'
    $script:ServerConf['web_admin'] = 'true'
    Write-UTRenderedFiles -SystemDir $sys | Out-Null
    $ini = Get-Content -Raw -LiteralPath (Join-Path $sys 'TDMServer.ini')
    if ($ini.Contains('DoUplink=True') -eq $false) { throw 'advertise did not enable uplink' }
    if ($ini.Contains('bEnabled=True') -eq $false) { throw 'web admin stayed off' }
    if ($ini.Contains('ServerActors=UWeb.WebServer') -eq $false) { throw 'web admin actor missing' }

    $script:ServerConf['start_map'] = 'random'
    $map = Write-UTRenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient'
    $pool = @((Get-UTMapList (Get-UTServerValue 'maps' '')))
    if ($pool -notcontains $map) { throw "random start map was not in maps: $map" }
    $ini = Get-Content -Raw -LiteralPath (Join-Path $sys 'TDMServer.ini')
    if ($ini.Contains("Maps[0]=$map.unr") -eq $false) { throw "rotation did not start on $map" }

    $script:ServerConf['start_map'] = 'DM-Fractal'
    $map = Write-UTRenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient'
    if ($map -ne 'DM-Fractal') { throw "start_map override failed: $map" }

    $map = Write-UTRenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient' -StartMap 'DM-Turbine'
    if ($map -ne 'DM-Turbine') { throw "cli map override failed: $map" }
    Write-Host 'render-config.ps1: ok'
}
finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force
}
