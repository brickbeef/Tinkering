# Check Urban Terror config rendering, friendly fire, rotation, bots, shortcuts, and binaries.
[CmdletBinding()]
param()

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'windows\lib\Common.ps1')

$failures = 0
function Assert-True([bool]$Condition, [string]$Message) {
    if ($Condition) { Write-Host "PASS  $Message" }
    else { Write-Host "FAIL  $Message"; $script:failures++ }
}

$game = Get-UrTGameDir
Assert-True (Test-Path -LiteralPath (Join-Path $game 'Quake3-UrT-Ded.exe')) 'dedicated server binary game\Quake3-UrT-Ded.exe exists'
Assert-True (Test-Path -LiteralPath (Join-Path $game 'Quake3-UrT.exe')) 'client binary game\Quake3-UrT.exe exists'

$installed = @(Get-UrTInstalledMaps $game)
Assert-True ($installed.Count -ge 10) "found $($installed.Count) installed maps that have .aas bot navigation files"
Assert-True ($installed -notcontains 'ut4_jumpents') 'jump map without bot support is not in the bot-map list'

$conf = Read-UrTServerConf
Assert-True ($conf['FRIENDLY_FIRE'] -eq '0') 'config\server.conf has FRIENDLY_FIRE=0'
Assert-True ($conf['SERVER_PORT'] -eq '27960') 'config\server.conf default port is 27960'

$starts = @()
for ($i = 0; $i -lt 6; $i++) {
    $r = Write-UrTRenderedFiles -Installed $installed
    $starts += $r.StartMap
}
$cfgPath = Join-Path (Get-UrTServerHome) 'q3ut4\server.cfg'
$cyclePath = Join-Path (Get-UrTServerHome) 'q3ut4\mapcycle.txt'
$cfg = [System.IO.File]::ReadAllText($cfgPath)
$cycle = @(Get-Content -LiteralPath $cyclePath | Where-Object { $_.Trim() })

Assert-True ($cfg -match 'set g_friendlyfire "0"') 'generated server.cfg sets g_friendlyfire 0'
Assert-True ($cfg -notmatch 'set g_friendlyfire "[12]"') 'generated server.cfg never turns friendly fire on'
Assert-True ($cfg -match 'set bot_enable "1"') 'generated server.cfg enables bots'
Assert-True ($cfg -match 'set g_gametype "3"') 'generated server.cfg defaults to Team Deathmatch (3)'
Assert-True ($cfg -match 'set sv_pure "0"') 'generated server.cfg sets sv_pure 0'
Assert-True ($cfg -match 'set sv_master2 ""') 'LAN_ONLY clears master servers'
Assert-True ($cfg -match 'set net_port "27960"') 'generated server.cfg uses port 27960'
Assert-True ($cfg -notmatch '@@') 'generated server.cfg has no leftover placeholders'
Assert-True ($cycle.Count -eq $installed.Count) "mapcycle.txt lists all $($installed.Count) bot maps"
$bad = @($cycle | Where-Object { $installed -notcontains $_ })
Assert-True ($bad.Count -eq 0) 'every map in mapcycle.txt is installed and has an .aas file'
$launch = Read-UrTLaunch
Assert-True ($launch['BOT_MIN_PLAYERS'] -eq '12') 'bot keeper target is BOT_MIN_PLAYERS=12'
Assert-True ($launch['BOT_SKILL'] -eq '4') 'bot keeper skill is BOT_SKILL=4'
Assert-True ($cfg -match ('(?m)^map ' + [regex]::Escape($cycle[0]) + '\s*$')) 'server.cfg starts on the first map of mapcycle.txt'
if (Test-UrTTrue $conf['RANDOM_START_MAP']) {
    $distinct = @($starts | Sort-Object -Unique)
    Assert-True ($distinct.Count -ge 2) ("random start map varies between launches: " + ($starts -join ', '))
}

# Named modes render to the right number.
foreach ($pair in @(@('ffa', '0'), @('ts', '4'), @('cah', '6'), @('ctf', '7'), @('bomb', '8'))) {
    Assert-True ((Get-UrTGameMode $pair[0]) -eq [int]$pair[1]) "GAME_MODE $($pair[0]) maps to $($pair[1])"
}

$sh = New-Object -ComObject WScript.Shell
$expected = @{
    'Urban Terror Server (Start-Stop).lnk' = 'toggle-server.ps1'
    'Urban Terror.lnk' = 'launch-client.ps1'
}
foreach ($name in $expected.Keys) {
    $path = Join-Path $root $name
    $exists = Test-Path -LiteralPath $path
    Assert-True $exists "shortcut $name exists in the project folder"
    if ($exists) {
        $lnk = $sh.CreateShortcut($path)
        Assert-True ($lnk.Arguments -like "*windows\$($expected[$name])*") "shortcut $name runs windows\$($expected[$name])"
    }
}
$lnks = @(Get-ChildItem -LiteralPath $root -Filter '*.lnk' -File)
Assert-True ($lnks.Count -eq 2) "exactly two shortcuts in the project folder (found $($lnks.Count))"

# Leave the generated config in the default shuffled state.
[void](Write-UrTRenderedFiles -Installed $installed)

Write-Host ''
if ($failures -gt 0) { Write-Host "$failures check(s) failed"; exit 1 }
Write-Host 'All checks passed.'
