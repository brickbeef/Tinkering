# Render the dedicated-server files and check the private-server defaults.
Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'windows\lib\Common.ps1')

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("xon-test-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
try {
    $env:XON_CONFIG_DIR = $tmp
    $env:XON_PROJECT_ROOT = $root
    Copy-Item -LiteralPath (Join-Path $root 'config\server.conf') -Destination (Join-Path $tmp 'server.conf')
    Copy-Item -LiteralPath (Join-Path $root 'config\home-server.cfg.template') -Destination (Join-Path $tmp 'home-server.cfg.template')
    Copy-Item -LiteralPath (Join-Path $root 'config\bots-live-lobby.txt') -Destination (Join-Path $tmp 'bots-live-lobby.txt')
    $envLines = @(
        'XONOTIC_INSTALL=/tmp/xon-test'
        'ADMIN_PASSWORD=AdminPass1234567890'
        'PASSWORDS_SHOWN=1'
    )
    Set-Content -LiteralPath (Join-Path $tmp 'local.env') -Value $envLines -Encoding ascii

    $script:ServerConf = @{}
    $script:LocalConf = @{}
    Read-XonConfFile -Path (Join-Path $tmp 'server.conf') -Target $script:ServerConf
    Read-XonConfFile -Path (Join-Path $tmp 'local.env') -Target $script:LocalConf
    $game = Join-Path $tmp 'game'
    Write-XonRenderedFiles -GameDir $game | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\data\server.cfg'))
    $bots = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\data\bots-live-lobby.txt'))

    function Assert-Has([string]$Needle, [string]$Haystack, [string]$Label) {
        if (-not $Haystack.Contains($Needle)) { throw "missing [$Needle] in $Label" }
    }
    function Assert-Lacks([string]$Needle, [string]$Haystack, [string]$Label) {
        if ($Haystack.Contains($Needle)) { throw "unexpected [$Needle] in $Label" }
    }
    Assert-Has 'sv_public 0' $init 'home-server'
    Assert-Has 'rcon_password "AdminPass1234567890"' $init 'home-server'
    Assert-Has 'bot_join_empty 1' $init 'home-server'
    Assert-Has 'skill 10' $init 'home-server'
    Assert-Has 'skill_auto 0' $init 'home-server'
    Assert-Has 'bot_config_file bots-live-lobby.txt' $init 'home-server'
    Assert-Has 'bot_prefix ""' $init 'home-server'
    Assert-Has 'sv_taunt 1' $init 'home-server'
    Assert-Has 'sv_autotaunt 1' $init 'home-server'
    Assert-Has 'Brick' $bots 'bots-live-lobby.txt'
    Assert-Has 'RailRat' $bots 'bots-live-lobby.txt'
    Assert-Has 'maxplayers 18' $init 'home-server'
    Assert-Has 'minplayers 16' $init 'home-server'
    Assert-Has 'minplayers_per_team 8' $init 'home-server'
    Assert-Has 'g_maplist stormkeep' $init 'home-server'
    Assert-Has 'gametype ctf' $init 'home-server'
    Assert-Has 'g_instagib 1' $init 'home-server'
    Assert-Lacks 'sv_public 1' $init 'home-server'
    Assert-Lacks '__' $init 'home-server'

    $confPath = Join-Path $tmp 'server.conf'
    $confText = [System.IO.File]::ReadAllText($confPath).Replace('advertise=false', 'advertise=true')
    [System.IO.File]::WriteAllText($confPath, $confText)
    $script:ServerConf = @{}
    Read-XonConfFile -Path $confPath -Target $script:ServerConf
    Write-XonRenderedFiles -GameDir $game | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\data\server.cfg'))
    Assert-Has 'sv_public 1' $init 'advertised home-server'

    $bad = [regex]::Replace($confText, '(?m)^rotation=.*$', 'rotation=tdm:stormkeep,tdm:bad map')
    [System.IO.File]::WriteAllText($confPath, $bad)
    $script:ServerConf = @{}
    Read-XonConfFile -Path $confPath -Target $script:ServerConf
    $threw = $false
    try { Test-XonServerConf } catch { $threw = $true }
    if (-not $threw) { throw 'bad map was accepted' }
    Write-Host 'render checks passed'
}
finally {
    Remove-Item Env:XON_CONFIG_DIR -ErrorAction SilentlyContinue
    Remove-Item Env:XON_PROJECT_ROOT -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
