# Render the dedicated-server files and check the private-server defaults.
Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'windows\lib\Common.ps1')

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("sauer-test-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
try {
    $env:SAUER_CONFIG_DIR = $tmp
    $env:SAUER_PROJECT_ROOT = $root
    Copy-Item -LiteralPath (Join-Path $root 'config\server.conf') -Destination (Join-Path $tmp 'server.conf')
    Copy-Item -LiteralPath (Join-Path $root 'config\server-init.cfg.template') -Destination (Join-Path $tmp 'server-init.cfg.template')
    Copy-Item -LiteralPath (Join-Path $root 'config\home-join.cfg.template') -Destination (Join-Path $tmp 'home-join.cfg.template')
    $envLines = @(
        'SAUER_INSTALL=/tmp/sauer-test'
        'ADMIN_PASSWORD=AdminPass1234567890'
        'GAME_PASSWORD=GamePass1234567890'
        'PASSWORDS_SHOWN=1'
    )
    Set-Content -LiteralPath (Join-Path $tmp 'local.env') -Value $envLines -Encoding ascii

    $script:ServerConf = @{}
    $script:LocalConf = @{}
    $pinned = [System.IO.File]::ReadAllText((Join-Path $tmp 'server.conf')).Replace('start_map=random', 'start_map=complex')
    [System.IO.File]::WriteAllText((Join-Path $tmp 'server.conf'), $pinned)
    Read-SauerConfFile -Path (Join-Path $tmp 'server.conf') -Target $script:ServerConf
    Read-SauerConfFile -Path (Join-Path $tmp 'local.env') -Target $script:LocalConf
    $game = Join-Path $tmp 'game'
    Write-SauerRenderedFiles -GameDir $game | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'server-init.cfg'))
    $join = [System.IO.File]::ReadAllText((Join-Path $game 'home-join.cfg'))

    function Assert-Has([string]$Needle, [string]$Haystack, [string]$Label) {
        if (-not $Haystack.Contains($Needle)) { throw "missing [$Needle] in $Label" }
    }
    function Assert-Lacks([string]$Needle, [string]$Haystack, [string]$Label) {
        if ($Haystack.Contains($Needle)) { throw "unexpected [$Needle] in $Label" }
    }
    Assert-Has 'updatemaster 0' $init 'server-init'
    Assert-Has 'publicserver 0' $init 'server-init'
    Assert-Has 'serverport 28785' $init 'server-init'
    Assert-Has 'maxclients 18' $init 'server-init'
    Assert-Has 'serverbotlimit 16' $init 'server-init'
    Assert-Has 'botbalance 1' $init 'server-init'
    Assert-Has 'serverpass "GamePass1234567890"' $init 'server-init'
    Assert-Has 'adminpass "AdminPass1234567890"' $init 'server-init'
    Assert-Has 'maprotation "ffa" "complex academy metl2"' $init 'server-init'
    Assert-Has 'mode 0' $init 'server-init'
    Assert-Has 'map "complex"' $init 'server-init'
    Assert-Has 'maprotation "ctf" "dust2"' $init 'server-init'
    Assert-Lacks 'updatemaster 1' $init 'server-init'
    Assert-Lacks '__' $init 'server-init'
    Assert-Lacks '__' $join 'home-join'
    Assert-Has 'setmaster "AdminPass1234567890"' $join 'home-join'
    Assert-Has 'connect 127.0.0.1 28785 "GamePass1234567890"' $join 'home-join'
    if ($join.Contains('addbot 75') -eq $false) { throw 'skill spread min missing' }
    if ($join.Contains('addbot 95') -eq $false) { throw 'skill spread max missing' }
    $bots = ([regex]::Matches($join, 'addbot [0-9]')).Count
    if ($bots -ne 16) { throw "expected 16 addbot lines, got $bots" }
    if ($join.Contains('botbalance 1') -eq $false) { throw 'botbalance missing from home-join' }

    $confPath = Join-Path $tmp 'server.conf'
    $confText = [System.IO.File]::ReadAllText($confPath).Replace('advertise=false', 'advertise=true')
    [System.IO.File]::WriteAllText($confPath, $confText)
    $script:ServerConf = @{}
    Read-SauerConfFile -Path $confPath -Target $script:ServerConf
    Write-SauerRenderedFiles -GameDir $game | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'server-init.cfg'))
    Assert-Has 'updatemaster 1' $init 'advertised server-init'

    $bad = $confText + "`nrotation=ffa:complex,siege:dust2`n"
    # The file already has a rotation line. Replace it.
    $bad = [regex]::Replace($confText, '(?m)^rotation=.*$', 'rotation=ffa:complex,siege:dust2')
    [System.IO.File]::WriteAllText($confPath, $bad)
    $script:ServerConf = @{}
    Read-SauerConfFile -Path $confPath -Target $script:ServerConf
    $threw = $false
    try { Test-SauerServerConf } catch { $threw = $true }
    if (-not $threw) { throw 'bad mode was accepted' }

    $script:ServerConf['rotation'] = 'ffa:complex,ffa:academy,ffa:metl2,instagib:turbine,capture:dust2,ctf:dust2'
    $script:ServerConf['start_map'] = 'random'
    Write-SauerRenderedFiles -GameDir $game | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'server-init.cfg'))
    if ($init -notmatch '(?m)^map "([A-Za-z0-9_-]+)"\r?$') { throw 'start map command missing' }
    $pool = @('complex', 'academy', 'metl2', 'turbine', 'dust2')
    if ($pool -notcontains $Matches[1]) { throw "random start map was not in the rotation: $($Matches[1])" }

    $script:ServerConf['start_map'] = 'academy'
    Write-SauerRenderedFiles -GameDir $game | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'server-init.cfg'))
    Assert-Has 'map "academy"' $init 'start_map academy'
    Assert-Has 'maprotation "ffa" "academy metl2 complex"' $init 'rotated ffa list'

    Write-SauerRenderedFiles -GameDir $game -StartMap 'instagib:turbine' | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'server-init.cfg'))
    Assert-Has 'mode 3' $init 'cli instagib'
    Assert-Has 'map "turbine"' $init 'cli turbine'
    Write-Host 'render checks passed'
}
finally {
    Remove-Item Env:SAUER_CONFIG_DIR -ErrorAction SilentlyContinue
    Remove-Item Env:SAUER_PROJECT_ROOT -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
