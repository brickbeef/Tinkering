# Build a Steam Workshop VPK for Alien Swarm Super Bots.
# PowerShell 5.1 compatible. Finds Alien Swarm: Reactive Drop (AppID 563560)
# and the game's vpk.exe, then writes dist\alien-swarm-super-bots.vpk and
# dist\preview.jpg.
[CmdletBinding()]
param(
    [string]$InstallPath,
    [string]$VpkExe,
    [switch]$StageOnly
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$localApp = $env:LOCALAPPDATA
if (-not $localApp) {
    $localApp = Join-Path $HOME '.local\state'
}
$script:SuperBotsLog = Join-Path $localApp 'alien-swarm-super-bots\setup.log'
$logDir = Split-Path -Parent $script:SuperBotsLog
if (-not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
}
try { Start-Transcript -Path $script:SuperBotsLog -Append | Out-Null } catch {
    Write-Host "Could not write the setup log: $script:SuperBotsLog"
}

function Write-SuperBotsFailure {
    param($ErrorRecord)
    $line = 0
    if ($ErrorRecord.InvocationInfo -and $ErrorRecord.InvocationInfo.ScriptLineNumber) {
        $line = $ErrorRecord.InvocationInfo.ScriptLineNumber
    }
    Write-Host ''
    Write-Host "Workshop pack failed at line $line."
    if ($ErrorRecord.InvocationInfo -and $ErrorRecord.InvocationInfo.PositionMessage) {
        Write-Host $ErrorRecord.InvocationInfo.PositionMessage
    }
    Write-Host $ErrorRecord.Exception.ToString()
    Write-Host "Log: $script:SuperBotsLog"
}

function Test-SuperBotsGameRoot {
    param([string]$Root)
    if (-not $Root) { return $false }
    return (Test-Path -LiteralPath (Join-Path $Root 'reactivedrop\GameInfo.txt'))
}

function Get-SuperBotsSteamRoots {
    $roots = New-Object System.Collections.Generic.List[string]
    $keys = @(
        'HKCU:\Software\Valve\Steam'
        'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam'
        'HKLM:\SOFTWARE\Valve\Steam'
    )
    foreach ($key in $keys) {
        try {
            $item = Get-ItemProperty -Path $key -ErrorAction Stop
            foreach ($name in @('SteamPath', 'InstallPath')) {
                $member = $item.PSObject.Properties[$name]
                if ($null -ne $member -and $member.Value) {
                    $roots.Add([string]$member.Value)
                }
            }
        }
        catch {
            continue
        }
    }
    foreach ($path in @("${env:ProgramFiles(x86)}\Steam", "$env:ProgramFiles\Steam")) {
        if ($path) { $roots.Add($path) }
    }
    return $roots
}

function Get-SuperBotsLibraryFolders {
    param([string]$SteamRoot)
    $folders = New-Object System.Collections.Generic.List[string]
    if ($SteamRoot) { $folders.Add($SteamRoot) }
    $vdf = Join-Path $SteamRoot 'steamapps\libraryfolders.vdf'
    if (-not (Test-Path -LiteralPath $vdf)) { return $folders }
    foreach ($line in Get-Content -LiteralPath $vdf) {
        if ($line -match '"path"\s+"([^"]+)"') {
            $folders.Add($Matches[1].Replace('\\', '\'))
        }
    }
    return $folders
}

function Find-SuperBotsGame {
    param([string]$OverridePath)
    if ($OverridePath) {
        $full = [System.IO.Path]::GetFullPath($OverridePath)
        if (Test-SuperBotsGameRoot $full) { return $full }
        throw "InstallPath is not an Alien Swarm: Reactive Drop folder: $full"
    }
    foreach ($steam in (Get-SuperBotsSteamRoots)) {
        foreach ($library in (Get-SuperBotsLibraryFolders -SteamRoot $steam)) {
            $candidate = Join-Path $library 'steamapps\common\Alien Swarm Reactive Drop'
            if (Test-SuperBotsGameRoot $candidate) { return $candidate }
        }
    }
    return $null
}

function Find-SuperBotsVpk {
    param(
        [string]$GameRoot,
        [string]$OverrideExe
    )
    if ($OverrideExe) {
        $full = [System.IO.Path]::GetFullPath($OverrideExe)
        if (Test-Path -LiteralPath $full) { return $full }
        throw "VpkExe was not found: $full"
    }
    $candidates = New-Object System.Collections.Generic.List[string]
    if ($GameRoot) {
        # Packaging guide: vpk.exe lives in the bin folder with Hammer and HLMV,
        # not the folder that includes client.dll.
        $candidates.Add((Join-Path $GameRoot 'bin\vpk.exe'))
        $candidates.Add((Join-Path $GameRoot 'bin\win64\vpk.exe'))
    }
    foreach ($steam in (Get-SuperBotsSteamRoots)) {
        foreach ($library in (Get-SuperBotsLibraryFolders -SteamRoot $steam)) {
            $candidates.Add((Join-Path $library 'steamapps\common\Alien Swarm Reactive Drop SDK\bin\vpk.exe'))
            $candidates.Add((Join-Path $library 'steamapps\common\Alien Swarm Reactive Drop\bin\vpk.exe'))
        }
    }
    foreach ($path in $candidates) {
        if ($path -and (Test-Path -LiteralPath $path)) { return $path }
    }
    return $null
}

function Copy-SuperBotsWorkshopTree {
    param(
        [string]$Source,
        [string]$Destination
    )
    if (Test-Path -LiteralPath $Destination) {
        Remove-Item -LiteralPath $Destination -Recurse -Force
    }
    New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    Get-ChildItem -LiteralPath $Source -Force | ForEach-Object {
        # Workshop upload rejects cfg files unless they are cfg/autoexec_<id>.cfg.
        if ($_.Name -eq 'cfg') { return }
        $target = Join-Path $Destination $_.Name
        if ($_.PSIsContainer) {
            Copy-Item -LiteralPath $_.FullName -Destination $target -Recurse -Force
        }
        else {
            Copy-Item -LiteralPath $_.FullName -Destination $target -Force
        }
    }
}

try {
    $root = $PSScriptRoot
    $addon = Join-Path $root 'addon'
    $preview = Join-Path $root 'workshop\preview.jpg'
    $dist = Join-Path $root 'dist'
    $stageRoot = Join-Path $dist 'stage'
    $stage = Join-Path $stageRoot 'alien-swarm-super-bots'

    if (-not (Test-Path -LiteralPath (Join-Path $addon 'addoninfo.txt'))) {
        throw "Missing addoninfo.txt in $addon"
    }
    if (-not (Test-Path -LiteralPath $preview)) {
        throw "Missing Workshop preview at $preview"
    }
    $previewItem = Get-Item -LiteralPath $preview
    if ($previewItem.Length -gt 1MB) {
        throw "preview.jpg is larger than 1 MB."
    }

    if (-not (Test-Path -LiteralPath $dist)) {
        New-Item -ItemType Directory -Force -Path $dist | Out-Null
    }
    Copy-SuperBotsWorkshopTree -Source $addon -Destination $stage
    Copy-Item -LiteralPath $preview -Destination (Join-Path $dist 'preview.jpg') -Force
    Write-Host "Staged Workshop files in $stage"

    if ($StageOnly) {
        Write-Host 'StageOnly was set. No VPK was built.'
        return
    }

    $game = Find-SuperBotsGame -OverridePath $InstallPath
    if (-not $game) {
        throw 'Could not find Alien Swarm: Reactive Drop (Steam AppID 563560). Pass -InstallPath, or use -StageOnly to prepare the folder without packing.'
    }
    Write-Host "Using game folder: $game"

    $vpk = Find-SuperBotsVpk -GameRoot $game -OverrideExe $VpkExe
    if (-not $vpk) {
        throw @"
Could not find vpk.exe.
The packaging guide puts it in the game bin folder with Hammer and HLMV.
Install the Alien Swarm: Reactive Drop SDK / Hammer tools from Steam, or pass -VpkExe.
The staged folder is ready at $stage
"@
    }
    Write-Host "Using vpk.exe: $vpk"

    $built = Join-Path $stageRoot 'alien-swarm-super-bots.vpk'
    if (Test-Path -LiteralPath $built) {
        Remove-Item -LiteralPath $built -Force
    }
    & $vpk $stage
    if ($LASTEXITCODE -ne 0) {
        throw "vpk.exe failed with exit $LASTEXITCODE"
    }
    if (-not (Test-Path -LiteralPath $built)) {
        throw "vpk.exe finished but $built was not created."
    }
    $outVpk = Join-Path $dist 'alien-swarm-super-bots.vpk'
    Copy-Item -LiteralPath $built -Destination $outVpk -Force

    Write-Host @"

Workshop files are ready:
  $outVpk
  $(Join-Path $dist 'preview.jpg')

In Alien Swarm: Reactive Drop:
  1. Enable the developer console.
  2. Open Workshop, then Manage.
  3. First time: set rd_workshop_allow_item_creation 1, then Create New Add-On.
  4. Edit the new item, choose the VPK and preview.jpg, then Publish.

The game adds the Challenge tag automatically because the VPK contains resource/challenges/alien_swarm_super_bots.txt.
Log: $script:SuperBotsLog
"@
}
catch {
    Write-SuperBotsFailure $_
    exit 1
}
finally {
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
}
