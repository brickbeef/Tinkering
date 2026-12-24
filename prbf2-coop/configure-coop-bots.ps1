# Apply or restore Local Co-op bot presets for Project Reality: BF2.
# Modified files are fine offline. Online play verifies the original files.
[CmdletBinding()]
param(
    [string]$InstallPath,
    [ValidateSet(32, 64, 90)]
    [int]$Preset = 64,
    [ValidateRange(0.1, 1.0)]
    [double]$Skill = 0.85,
    [ValidateRange(0, 100)]
    [int]$TeamRatio = 100,
    [ValidateRange(1, 16)]
    [int]$MaxPlayers = 4,
    [ValidateRange(25, 400)]
    [int]$TicketRatio = 150,
    [ValidateRange(5, 60)]
    [int]$SpawnTime = 20,
    [string]$Map = '',
    [switch]$RestoreDefaults
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$script:Prbf2SetupLog = $null
if ($env:LOCALAPPDATA) {
    $script:Prbf2SetupLog = Join-Path $env:LOCALAPPDATA 'prbf2-coop\setup.log'
}
else {
    $script:Prbf2SetupLog = Join-Path ([System.IO.Path]::GetTempPath()) 'prbf2-coop-setup.log'
}
$logDir = Split-Path -Parent $script:Prbf2SetupLog
if (-not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
}
try { Start-Transcript -Path $script:Prbf2SetupLog -Append | Out-Null } catch {
    Write-Host "Could not write the setup log: $script:Prbf2SetupLog"
}

function Write-Prbf2ConfigureFailure {
    param($ErrorRecord)
    $line = 0
    if ($ErrorRecord.InvocationInfo -and $ErrorRecord.InvocationInfo.ScriptLineNumber) {
        $line = $ErrorRecord.InvocationInfo.ScriptLineNumber
    }
    Write-Host ''
    Write-Host "Configure failed at line $line."
    if ($ErrorRecord.InvocationInfo -and $ErrorRecord.InvocationInfo.PositionMessage) {
        Write-Host $ErrorRecord.InvocationInfo.PositionMessage
    }
    Write-Host $ErrorRecord.Exception.ToString()
    if ($ErrorRecord.ScriptStackTrace) {
        Write-Host $ErrorRecord.ScriptStackTrace
    }
    Write-Host "Log: $script:Prbf2SetupLog"
}

try {
$common = Join-Path $PSScriptRoot 'lib\Common.ps1'
if ($env:OS -eq 'Windows_NT') {
    try { Unblock-File -LiteralPath $common -ErrorAction SilentlyContinue } catch { Write-Verbose $_.Exception.Message }
}
. $common

if ($InstallPath) {
    $gameDir = [System.IO.Path]::GetFullPath($InstallPath)
}
else {
    $gameDir = Find-Prbf2ExistingInstall -Preferred ''
    if (-not $gameDir) { $gameDir = Get-Prbf2SavedInstall }
}
if (-not $gameDir -or -not (Test-Path -LiteralPath $gameDir)) {
    throw 'Project Reality: BF2 is not installed. Run setup-prbf2.ps1 first, or pass -InstallPath.'
}

$aiPath = Get-Prbf2AiDefaultPath -GameDir $gameDir
$modSettings = Get-Prbf2ModServerSettingsPath -GameDir $gameDir
$maplist = Get-Prbf2MaplistPath -GameDir $gameDir
if (-not $aiPath) {
    throw "Could not find mods\pr\ai\AIDefault.ai under $gameDir"
}
if (-not $modSettings) {
    throw "Could not find mods\pr\settings\ServerSettings.con under $gameDir"
}

$profileSettings = @(Get-Prbf2ProfileServerSettings)
$targets = New-Object System.Collections.Generic.List[string]
$targets.Add($aiPath)
$targets.Add($modSettings)
if ($maplist) { $targets.Add($maplist) }
foreach ($p in $profileSettings) { $targets.Add($p) }

if ($RestoreDefaults) {
    $restored = 0
    foreach ($path in $targets) {
        if (Restore-Prbf2File -GameDir $gameDir -SourcePath $path) { $restored++ }
    }
    if ($restored -lt 1) {
        throw 'No backups were found. Nothing was restored.'
    }
    Write-Host @"

Restored $restored original file(s).
Online play verifies the original files. Start PR Launcher after this restore
if you want to play online.

Game folder: $gameDir
Log:         $script:Prbf2SetupLog
"@
    return
}

$presetInfo = Get-Prbf2Preset -BotCount $Preset
$skillInfo = ConvertTo-Prbf2Skill -Skill $Skill
$ratio = $TeamRatio
if ($ratio -lt 0) { $ratio = 0 }
if ($ratio -gt 100) { $ratio = 100 }

$team1 = [int][math]::Floor(($presetInfo.CoopBotCount * $ratio) / 100)
$team2 = $presetInfo.MaxNBots - $team1

foreach ($path in $targets) {
    Backup-Prbf2File -GameDir $gameDir -SourcePath $path
}

$aiText = Read-Prbf2TextFile -Path $aiPath
$aiText = Update-Prbf2AiDefaultText -Text $aiText -MaxNBots $presetInfo.MaxNBots -Skill $skillInfo.Skill
Write-Prbf2TextFile -Path $aiPath -Text $aiText
Write-Prbf2Log "Updated $aiPath"

$settingsPaths = New-Object System.Collections.Generic.List[string]
$settingsPaths.Add($modSettings)
foreach ($p in $profileSettings) { $settingsPaths.Add($p) }

foreach ($path in $settingsPaths) {
    $text = Read-Prbf2TextFile -Path $path
    $text = Update-Prbf2ServerSettingsText -Text $text -MaxPlayers $MaxPlayers -CoopBotCount $presetInfo.CoopBotCount -CoopBotRatio $ratio -Difficulty $skillInfo.Difficulty -TicketRatio $TicketRatio -SpawnTime $SpawnTime
    Write-Prbf2TextFile -Path $path -Text $text
    Write-Prbf2Log "Updated $path"
}

$startMapNote = 'maplist.con was not found, so the Local Co-op screen still picks the map.'
if ($maplist) {
    $mapText = Read-Prbf2TextFile -Path $maplist
    $mapText = Update-Prbf2MaplistText -Text $mapText -StartMap $Map
    Write-Prbf2TextFile -Path $maplist -Text $mapText
    Write-Prbf2Log "Updated $maplist"
    $parsed = Get-Prbf2MaplistEntries -Text $mapText
    if ($parsed.Pool.Count -gt 0) {
        $startMapNote = ('Starting map:   {0} {1} {2}' -f $parsed.Pool[0].Map, $parsed.Pool[0].Mode, $parsed.Pool[0].Layer)
    }
}

Write-Host @"

Local Co-op preset $($presetInfo.Name) is applied.
  Total bots:     $($presetInfo.MaxNBots)
  Team split:     $team1 vs $team2  (ratio $ratio)
  Bot skill:      $($skillInfo.Skill)  (difficulty $($skillInfo.Difficulty))
  Max players:    $MaxPlayers
  Ticket ratio:   $TicketRatio
  Spawn time:     $SpawnTime
  $startMapNote

Start the game with PRLauncher.exe, not BF2.exe.
Create an offline profile if you have not already.
Pick Co-operative, then Create Local.

These file changes are for offline Local Co-op. Online play verifies the
original files. Run this script with -RestoreDefaults before going online.

Game folder: $gameDir
Log:         $script:Prbf2SetupLog
"@
}
catch {
    Write-Prbf2ConfigureFailure $_
    exit 1
}
finally {
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
}
