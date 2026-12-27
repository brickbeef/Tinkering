# Download Daggerfall Unity and the freeware game data, point the launcher
# at that data, and put a Daggerfall Unity shortcut in the project folder.
[CmdletBinding()]
param(
    [string]$InstallPath,
    [switch]$AcceptTos
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$script:DFUSetupLog = Join-Path $env:LOCALAPPDATA 'daggerfall-unity\setup.log'
$logDir = Split-Path -Parent $script:DFUSetupLog
if (-not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
}
try { Start-Transcript -Path $script:DFUSetupLog -Append | Out-Null } catch {
    Write-Host "Could not write the setup log: $script:DFUSetupLog"
}

function Write-DFUSetupFailure {
    param($ErrorRecord)
    $line = 0
    if ($ErrorRecord.InvocationInfo -and $ErrorRecord.InvocationInfo.ScriptLineNumber) {
        $line = $ErrorRecord.InvocationInfo.ScriptLineNumber
    }
    Write-Host ''
    Write-Host "Setup failed at line $line."
    if ($ErrorRecord.InvocationInfo -and $ErrorRecord.InvocationInfo.PositionMessage) {
        Write-Host $ErrorRecord.InvocationInfo.PositionMessage
    }
    Write-Host $ErrorRecord.Exception.ToString()
    if ($ErrorRecord.ScriptStackTrace) {
        Write-Host $ErrorRecord.ScriptStackTrace
    }
    Write-Host "Log: $script:DFUSetupLog"
}

try {
Unblock-File -LiteralPath (Join-Path $PSScriptRoot 'lib\Common.ps1') -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

function Confirm-DFUTerms {
    Write-Host @'

Daggerfall Unity is the free engine from https://github.com/Interkarma/daggerfall-unity
(release v1.1.1-cve-2025, the stable 1.1.1 security update).

The game data is the DaggerfallGameFiles.zip the DFU install guide points at.
Bethesda released classic Daggerfall as freeware. The archive is game data
for Daggerfall Unity. It is not a standalone copy of the original game.

  https://github.com/Interkarma/daggerfall-unity/wiki/Installing-Daggerfall-Unity-Cross-Platform

Setup checks the SHA-256 of both downloads. It does not try another site.

'@
    if ($AcceptTos) { return }
    if ([Console]::IsInputRedirected) {
        throw 'Re-run with -AcceptTos to confirm the Daggerfall Unity download and the freeware game data.'
    }
    $answer = Read-Host 'Type YES to download Daggerfall Unity and the freeware game data'
    if ($answer -ne 'YES') { throw 'Installation cancelled.' }
}

function Install-DFUShortcut {
    param(
        [string]$Name,
        [string]$ExePath
    )
    $desktop = Split-Path -Parent $PSScriptRoot
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut((Join-Path $desktop "$Name.lnk"))
    $shortcut.TargetPath = $ExePath
    $shortcut.WorkingDirectory = (Split-Path -Parent $ExePath)
    $shortcut.WindowStyle = 1
    $shortcut.Description = $Name
    $shortcut.IconLocation = "$ExePath,0"
    $shortcut.Save()
}

if (-not (Get-Command curl.exe -ErrorAction SilentlyContinue)) {
    throw 'curl.exe is required. It is included with Windows 10 and later.'
}

if ($InstallPath) {
    $destination = [System.IO.Path]::GetFullPath($InstallPath)
}
else {
    $destination = Get-DFUDefaultGameDir
}

$engineReady = Test-DFUEngine $destination
$dataReady = Test-DFUData $destination
if (-not $engineReady -or -not $dataReady) {
    Confirm-DFUTerms
}
if (-not (Test-Path -LiteralPath $destination)) {
    New-Item -ItemType Directory -Force -Path $destination | Out-Null
}

$cache = Get-DFUCacheDir
if (-not $engineReady) {
    $zip = Join-Path $cache $script:DFUWindowsName
    Write-DFULog "Downloading Daggerfall Unity $($script:DFUReleaseId) for Windows (about 48 MB)."
    Get-DFUVerifiedFile -Destination $zip -Size $script:DFUWindowsSize -Sha256 $script:DFUWindowsSha256 -Url $script:DFUWindowsUrl
    Write-DFULog "Extracting Daggerfall Unity into $destination"
    Expand-DFUZip -Zip $zip -Destination $destination
    if (-not (Test-DFUEngine $destination)) {
        throw "The Daggerfall Unity zip did not contain DaggerfallUnity.exe."
    }
}
else {
    Write-DFULog "Using existing Daggerfall Unity at $destination"
}

if (-not $dataReady) {
    $dataZip = Join-Path $cache $script:DFUDataName
    $dataDir = Join-Path $destination 'daggerfall'
    Write-DFULog 'Downloading the freeware Daggerfall game data (about 145 MB).'
    Get-DFUVerifiedFile -Destination $dataZip -Size $script:DFUDataSize -Sha256 $script:DFUDataSha256 -Url $script:DFUDataUrl
    Write-DFULog "Extracting game data into $dataDir"
    Expand-DFUZip -Zip $dataZip -Destination $dataDir
    if (-not (Test-DFUData $destination)) {
        throw "The game data zip did not contain the arena2 files DFU needs."
    }
}
else {
    Write-DFULog 'Game data is already in daggerfall\arena2.'
}

Write-DFUSettings -GameDir $destination
$marker = Join-Path $destination 'daggerfall-unity-release.txt'
Set-Content -LiteralPath $marker -Value $script:DFUReleaseId -Encoding ascii

$envFile = Join-Path (Get-DFUConfigDir) 'local.env'
$script:LocalConf['DFU_INSTALL'] = $destination
Write-DFULocalEnv -Path $envFile

$exe = Get-DFUEngineExe $destination
Install-DFUShortcut -Name 'Daggerfall Unity' -ExePath $exe

Write-Host @"

Project-folder shortcut:
  Daggerfall Unity   starts the game. The folder picker does not appear.
                     The launcher opens on the play screen. Click Play.

Game folder: $destination
Game data:   $(Join-Path $destination 'daggerfall')
Settings:    $(Join-Path $destination 'PortableAppdata\settings.ini')
Log:         $script:DFUSetupLog
"@
}
catch {
    Write-DFUSetupFailure $_
    exit 1
}
finally {
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
}
