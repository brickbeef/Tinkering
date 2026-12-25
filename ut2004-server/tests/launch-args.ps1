# Check start-server parameter parsing without launching the game.
Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$start = Join-Path $root 'windows\start-server.ps1'
$errs = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($start, [ref]$null, [ref]$errs)
if ($errs) { throw ($errs | ForEach-Object { $_.Message } | Out-String) }
$params = @($ast.ParamBlock.Parameters | ForEach-Object { $_.Name.VariablePath.UserPath })
if ($params -notcontains 'Map') { throw 'start-server.ps1 is missing -Map' }
if ($params -notcontains 'Preset') { throw 'start-server.ps1 is missing -Preset' }

$setup = Get-Content -Raw -LiteralPath (Join-Path $root 'windows\setup.ps1')
foreach ($needle in @(
        "Install-U4Shortcut -Name 'UT2004 Server' -ScriptName 'start-server.ps1'"
        "Install-U4Shortcut -Name 'UT2004 Space Hulk Invasion' -ScriptName 'start-server.ps1' -IconPath `$icon -ExtraArgs '-Preset space-hulk-invasion'"
        "Install-U4Shortcut -Name 'UT2004 Space Hulk Assault' -ScriptName 'start-server.ps1' -IconPath `$icon -ExtraArgs '-Preset space-hulk-assault'"
        'UT2004 Space Hulk Invasion    starts the Space Hulk Invasion preset.'
        'UT2004 Space Hulk Assault     starts the Space Hulk Assault preset.'
    )) {
    if ($setup.Contains($needle) -eq $false) { throw "setup.ps1 is missing $needle" }
}

. (Join-Path $root 'windows\lib\Common.ps1')
$script:U4CliPreset = 'space-hulk-invasion'
$script:ServerConf = @{
    preset     = ''
    game_type  = 'onslaught'
    maps       = ''
    min_players = '16'
    max_players = '18'
    bot_skill  = '4'
    mutators   = ''
}
Import-U4Preset
if ((Get-U4GameType) -ne 'invasion') { throw 'cli preset did not switch to invasion' }
if ((Get-U4ServerValue 'min_players' '') -ne '8') { throw 'cli preset did not set the invasion squad size' }
$url = Get-U4ServerUrl 'DM-Deck17'
if ($url.Contains('mutator=XWeapons.MutArena,UnrealGame.MutBerserk,XWeapons.MutNoSuperWeapon') -eq $false) {
    throw "cli preset url missing mutators: $url"
}

$script:U4CliPreset = 'space-hulk-assault'
$script:ServerConf['min_players'] = '16'
$script:ServerConf['max_players'] = '18'
$script:ServerConf['bot_skill'] = '4'
$script:ServerConf['mutators'] = ''
$script:ServerConf['maps'] = ''
Import-U4Preset
if ((Get-U4GameType) -ne 'assault') { throw 'cli preset did not switch to assault' }
$url = Get-U4ServerUrl 'AS-MotherShip'
if ($url.Contains('MutArena')) { throw "assault preset loaded Arena: $url" }

Write-Host 'launch-args.ps1: ok'
