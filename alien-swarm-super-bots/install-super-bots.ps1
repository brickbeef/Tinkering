# Install the Alien Swarm Super Bots challenge addon into a Steam copy of
# Alien Swarm: Reactive Drop. Loose folders under reactivedrop\addons work
# when addonlist.txt enables them. A .vpk is built only when -PackVpk is set
# and the game's vpk.exe is present.
[CmdletBinding()]
param(
    [string]$InstallPath,
    [switch]$PackVpk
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
    Write-Host "Setup failed at line $line."
    if ($ErrorRecord.InvocationInfo -and $ErrorRecord.InvocationInfo.PositionMessage) {
        Write-Host $ErrorRecord.InvocationInfo.PositionMessage
    }
    Write-Host $ErrorRecord.Exception.ToString()
    if ($ErrorRecord.ScriptStackTrace) {
        Write-Host $ErrorRecord.ScriptStackTrace
    }
    Write-Host "Log: $script:SuperBotsLog"
}

function Write-SuperBotsLog {
    param([string]$Message)
    Write-Host $Message
}

function Get-SuperBotsProjectRoot {
    return $PSScriptRoot
}

function Get-SuperBotsAddonSource {
    return (Join-Path (Get-SuperBotsProjectRoot) 'addon')
}

function Test-SuperBotsGameRoot {
    param([string]$Root)
    if (-not $Root) { return $false }
    $gameInfo = Join-Path $Root 'reactivedrop\GameInfo.txt'
    $exe = Join-Path $Root 'reactivedrop.exe'
    if (Test-Path -LiteralPath $gameInfo) { return $true }
    if (Test-Path -LiteralPath $exe) { return $true }
    return $false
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
    $fixed = @(
        "${env:ProgramFiles(x86)}\Steam"
        "$env:ProgramFiles\Steam"
    )
    foreach ($path in $fixed) {
        if ($path) { $roots.Add($path) }
    }
    return $roots
}

function Get-SuperBotsLibraryFolders {
    param([string]$SteamRoot)
    $folders = New-Object System.Collections.Generic.List[string]
    if ($SteamRoot) { $folders.Add($SteamRoot) }
    $vdf = Join-Path $SteamRoot 'steamapps\libraryfolders.vdf'
    if (-not (Test-Path -LiteralPath $vdf)) {
        return $folders
    }
    foreach ($line in Get-Content -LiteralPath $vdf) {
        if ($line -match '"path"\s+"([^"]+)"') {
            $library = $Matches[1].Replace('\\', '\')
            $folders.Add($library)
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
            $manifest = Join-Path $library 'steamapps\appmanifest_563560.acf'
            if (Test-Path -LiteralPath $manifest) {
                if (Test-SuperBotsGameRoot $candidate) { return $candidate }
            }
        }
    }
    return $null
}

function Enable-SuperBotsAddonList {
    param(
        [string]$GameRoot,
        [string]$AddonName
    )
    $listPath = Join-Path $GameRoot 'reactivedrop\addonlist.txt'
    $lines = New-Object System.Collections.Generic.List[string]
    if (Test-Path -LiteralPath $listPath) {
        foreach ($line in Get-Content -LiteralPath $listPath) {
            $lines.Add($line)
        }
    }
    else {
        $lines.Add('"AddonList"')
        $lines.Add('{')
        $lines.Add('}')
    }
    $found = $false
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match ('"' + [regex]::Escape($AddonName) + '"')) {
            $lines[$i] = "`t`"$AddonName`"`t`"1`""
            $found = $true
        }
    }
    if (-not $found) {
        $insertAt = $lines.Count - 1
        if ($insertAt -lt 1) { $insertAt = $lines.Count }
        $lines.Insert($insertAt, "`t`"$AddonName`"`t`"1`"")
    }
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllLines($listPath, $lines.ToArray(), $utf8)
}

function Copy-SuperBotsTree {
    param(
        [string]$Source,
        [string]$Destination
    )
    if (Test-Path -LiteralPath $Destination) {
        Remove-Item -LiteralPath $Destination -Recurse -Force
    }
    New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    Copy-Item -Path (Join-Path $Source '*') -Destination $Destination -Recurse -Force
}

try {
    $source = Get-SuperBotsAddonSource
    if (-not (Test-Path -LiteralPath (Join-Path $source 'addoninfo.txt'))) {
        throw "Missing addon source at $source"
    }

    $game = Find-SuperBotsGame -OverridePath $InstallPath
    if (-not $game) {
        throw 'Could not find Alien Swarm: Reactive Drop (Steam AppID 563560). Pass -InstallPath to the game folder.'
    }
    Write-SuperBotsLog "Using game folder: $game"

    $addons = Join-Path $game 'reactivedrop\addons'
    if (-not (Test-Path -LiteralPath $addons)) {
        New-Item -ItemType Directory -Force -Path $addons | Out-Null
    }

    $dest = Join-Path $addons 'alien-swarm-super-bots'
    Write-SuperBotsLog "Installing loose addon to $dest"
    Copy-SuperBotsTree -Source $source -Destination $dest
    Enable-SuperBotsAddonList -GameRoot $game -AddonName 'alien-swarm-super-bots'

    if ($PackVpk) {
        $vpk = Join-Path $game 'bin\vpk.exe'
        if (-not (Test-Path -LiteralPath $vpk)) {
            throw "vpk.exe was not found at $vpk. Loose folder install is already in place."
        }
        Write-SuperBotsLog 'Packing a VPK with the game vpk.exe.'
        & $vpk $dest
        if ($LASTEXITCODE -ne 0) {
            throw "vpk.exe failed with exit $LASTEXITCODE"
        }
        $packed = Join-Path $addons 'alien-swarm-super-bots.vpk'
        if (Test-Path -LiteralPath $packed) {
            Enable-SuperBotsAddonList -GameRoot $game -AddonName 'alien-swarm-super-bots.vpk'
            Write-SuperBotsLog "Wrote $packed"
        }
    }

    Write-Host @"

Installed Alien Swarm Super Bots.

Start Alien Swarm: Reactive Drop.
Open Options, then Add-ons, and make sure Alien Swarm Super Bots is enabled.
Create a lobby, open Challenge, and select Alien Swarm Super Bots.
Pick at least one marine and start the mission. Empty slots fill with Sarge, Wildcat, Faith, and Crash.

In chat:
  !auto     bots run the mission
  !follow   bots stay with you
  !help     full command list

Loose folders in reactivedrop\addons work for this addon because the files are new names, not replacements of packed game files.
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
