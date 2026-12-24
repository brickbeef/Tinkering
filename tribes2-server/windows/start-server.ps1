# Start the dedicated Tribes 2 server in this window.
[CmdletBinding()]
param(
    [string]$Map
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

function Get-T2StartMapList {
    param([string]$Maps)
    $list = New-Object System.Collections.Generic.List[string]
    foreach ($raw in ($Maps -split ',')) {
        $name = $raw.Trim()
        if ($name.EndsWith('.mis')) { $name = $name.Substring(0, $name.Length - 4) }
        if ($name) { $list.Add($name) }
    }
    if ($list.Count -lt 1) { throw 'maps is empty.' }
    return $list
}

function Get-T2ChosenStartMap {
    param([string]$CliMap = '')
    $list = @(Get-T2StartMapList (Get-T2ServerValue 'maps' ''))
    $requested = $CliMap
    if (-not $requested) { $requested = Get-T2ServerValue 'start_map' 'random' }
    $requested = $requested.Trim()
    if ($requested.EndsWith('.mis')) { $requested = $requested.Substring(0, $requested.Length - 4) }
    if (-not $requested -or $requested.ToLowerInvariant() -eq 'random') {
        return [string]$list[(Get-Random -Maximum $list.Count)]
    }
    if ($requested -notmatch '^[A-Za-z0-9_]+$') {
        throw "start_map '$requested' must be random or a mission name."
    }
    return $requested
}

Read-T2ServerConfig
$install = Get-T2LocalValue 'T2_INSTALL'
if (-not (Test-T2Install $install)) {
    throw "No Tribes 2 install at $install. Run windows\setup.ps1."
}
$exe = Join-Path $install 'Tribes2.exe'
if ((Get-T2BotPack) -eq 'advbasebots' -and -not (Test-T2AdvBotsPresent $install)) {
    throw 'bot_pack=advbasebots, but the pack is not installed. Run windows\setup.ps1 again.'
}
[void](Write-T2RenderedFiles -GameDir $install)
$map = Get-T2ChosenStartMap -CliMap $Map
$prefsPath = Join-Path (Get-T2ModDir $install) 'prefs\ServerPrefs.cs'
$utf8 = New-Object System.Text.UTF8Encoding $false
$prefs = [System.IO.File]::ReadAllText($prefsPath)
$prefs = [regex]::Replace($prefs, '\$Host::Map = "[^"]*";', ('$Host::Map = "{0}";' -f $map))
[System.IO.File]::WriteAllText($prefsPath, $prefs, $utf8)
$nav = Join-Path $install "terrains\$map.nav"
$packNav = Join-Path $install "advbasebots\terrains\$map.nav"
if (-not (Test-Path -LiteralPath $nav) -and -not (Test-Path -LiteralPath $packNav)) {
    Write-T2Log "warning: terrains\$map.nav is not a loose file. Bots only play a map that has a navigation graph."
}
$pidFile = Join-Path $install 'HomeServer.pid'
if (Test-Path -LiteralPath $pidFile) {
    $old = (Get-Content -LiteralPath $pidFile -TotalCount 1).Trim()
    if ($old -and (Get-Process -Id $old -ErrorAction SilentlyContinue)) {
        Write-T2Log "The server is already running (pid $old)."
        return
    }
}
$launch = Get-T2LaunchArgs
$launch = [regex]::Replace($launch, '-mission \S+', "-mission $map")
$argumentList = $launch.Split(' ')
Write-T2Log ("Starting " + ($argumentList -join ' '))
$process = Start-Process -FilePath $exe -WorkingDirectory $install -ArgumentList $argumentList -PassThru -NoNewWindow
Set-Content -LiteralPath $pidFile -Value $process.Id -Encoding ascii
try {
    Wait-Process -Id $process.Id
}
finally {
    if (Test-Path -LiteralPath $pidFile) {
        Remove-Item -LiteralPath $pidFile -Force -ErrorAction SilentlyContinue
    }
}
