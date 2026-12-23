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
    Copy-Item -LiteralPath (Join-Path $root 'config\server.conf') -Destination (Join-Path $tmp 'server.conf')
    Copy-Item -LiteralPath (Join-Path $root 'config\server.cfg.template') -Destination (Join-Path $tmp 'server.cfg.template')
    Copy-Item -LiteralPath (Join-Path $root 'config\maprotation.cfg.template') -Destination (Join-Path $tmp 'maprotation.cfg.template')
    $envLines = @(
        'UNV_INSTALL=/tmp/unv-test'
        'ADMIN_PASSWORD=AdminPass1234567890'
        'GAME_PASSWORD=GamePass1234567890'
        'PASSWORDS_SHOWN=1'
    )
    Set-Content -LiteralPath (Join-Path $tmp 'local.env') -Value $envLines -Encoding ascii

    $script:ServerConf = @{}
    $script:LocalConf = @{}
    Read-UnvConfFile -Path (Join-Path $tmp 'server.conf') -Target $script:ServerConf
    Read-UnvConfFile -Path (Join-Path $tmp 'local.env') -Target $script:LocalConf
    $game = Join-Path $tmp 'game'
    Write-UnvRenderedFiles -GameDir $game | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\config\server.cfg'))
    $rotation = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\game\maprotation.cfg'))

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
    Assert-Has 'set g_bot_defaultFill 4' $init 'server.cfg'
    Assert-Has 'map plat23' $init 'server.cfg'
    Assert-Lacks 'set server.private 0' $init 'server.cfg'
    Assert-Lacks '__' $init 'server.cfg'
    Assert-Lacks '__' $rotation 'maprotation'
    Assert-Has 'bot fill 4 humans 3' $rotation 'maprotation'
    Assert-Has 'bot fill 4 aliens 3' $rotation 'maprotation'

    $confPath = Join-Path $tmp 'server.conf'
    $confText = [System.IO.File]::ReadAllText($confPath).Replace('advertise=false', 'advertise=true')
    [System.IO.File]::WriteAllText($confPath, $confText)
    $script:ServerConf = @{}
    Read-UnvConfFile -Path $confPath -Target $script:ServerConf
    Write-UnvRenderedFiles -GameDir $game | Out-Null
    $init = [System.IO.File]::ReadAllText((Join-Path $game 'home-server\config\server.cfg'))
    Assert-Has 'set server.private 0' $init 'advertised server.cfg'
    Assert-Has 'set sv_networkScope 2' $init 'advertised server.cfg'

    $bad = [regex]::Replace($confText, '(?m)^maps=.*$', 'maps=plat23,bad map')
    [System.IO.File]::WriteAllText($confPath, $bad)
    $script:ServerConf = @{}
    Read-UnvConfFile -Path $confPath -Target $script:ServerConf
    $threw = $false
    try { Test-UnvServerConf } catch { $threw = $true }
    if (-not $threw) { throw 'bad map was accepted' }
    Write-Host 'render checks passed'
}
finally {
    Remove-Item Env:UNV_CONFIG_DIR -ErrorAction SilentlyContinue
    Remove-Item Env:UNV_PROJECT_ROOT -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
