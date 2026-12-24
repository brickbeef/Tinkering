# Remove the Alien Swarm Super Bots addon from a Steam copy of
# Alien Swarm: Reactive Drop.
[CmdletBinding()]
param(
    [string]$InstallPath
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
    Write-Host "Uninstall failed at line $line."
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

function Disable-SuperBotsAddonList {
    param(
        [string]$GameRoot,
        [string]$AddonName
    )
    $listPath = Join-Path $GameRoot 'reactivedrop\addonlist.txt'
    if (-not (Test-Path -LiteralPath $listPath)) { return }
    $kept = New-Object System.Collections.Generic.List[string]
    foreach ($line in Get-Content -LiteralPath $listPath) {
        if ($line -match ('"' + [regex]::Escape($AddonName) + '"')) {
            continue
        }
        $kept.Add($line)
    }
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllLines($listPath, $kept.ToArray(), $utf8)
}

try {
    $game = Find-SuperBotsGame -OverridePath $InstallPath
    if (-not $game) {
        throw 'Could not find Alien Swarm: Reactive Drop (Steam AppID 563560). Pass -InstallPath to the game folder.'
    }
    $addons = Join-Path $game 'reactivedrop\addons'
    foreach ($name in @('alien-swarm-super-bots', 'alien-swarm-super-bots.vpk')) {
        $path = Join-Path $addons $name
        if (Test-Path -LiteralPath $path) {
            Remove-Item -LiteralPath $path -Recurse -Force
            Write-Host "Removed $path"
        }
        Disable-SuperBotsAddonList -GameRoot $game -AddonName $name
    }
    Write-Host "Uninstall finished. Log: $script:SuperBotsLog"
}
catch {
    Write-SuperBotsFailure $_
    exit 1
}
finally {
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
}
