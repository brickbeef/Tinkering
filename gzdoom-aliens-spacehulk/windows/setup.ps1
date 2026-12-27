# Download GZDoom, Freedoom Phase 2, the two total conversions, and the
# extra map packs, then put Aliens Eradication and Space Hulk Deathwing
# TC shortcuts in the project folder.
[CmdletBinding()]
param(
    [string]$InstallPath,
    [string]$AliensZip,
    [string]$SpaceHulkDir,
    [string]$NashGoreZip,
    [switch]$AcceptTos
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$script:GzdSetupLog = Join-Path $env:LOCALAPPDATA 'gzdoom-aliens-spacehulk\setup.log'
$logDir = Split-Path -Parent $script:GzdSetupLog
if (-not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
}
try { Start-Transcript -Path $script:GzdSetupLog -Append | Out-Null } catch {
    Write-Host "Could not write the setup log: $script:GzdSetupLog"
}

function Write-GzdSetupFailure {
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
    Write-Host "Log: $script:GzdSetupLog"
}

try {
Unblock-File -LiteralPath (Join-Path $PSScriptRoot 'lib\Common.ps1') -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

function Confirm-GzdTerms {
    Write-Host @'

This setup downloads free software only:
  GZDoom from https://github.com/ZDoom/gzdoom/releases
  Freedoom Phase 2 from https://github.com/freedoom/freedoom/releases
  Extra Doom II map packs from the /idgames mirrors
  DarkDoomZ from https://github.com/caligari87/darkdoomz/releases

Aliens: Eradication TC is tried from ModDB first. Scripted ModDB
downloads are often blocked, so setup then uses a GitHub zip that
contains the same pk3 and wad, then a local zip if you already have one.

Space Hulk: Deathwing TC is downloaded from the Google Drive files
named in the current ZDoom thread. If that fails, put the two pk3
files in a folder and pass -SpaceHulkDir.

NashGore NEXT is tried from ModDB, then from a local zip or pk3.

No paid Doom IWAD is required.

'@
    if ($AcceptTos) { return }
    if ([Console]::IsInputRedirected) {
        throw 'Re-run with -AcceptTos to confirm the free downloads.'
    }
    $answer = Read-Host 'Type YES to download GZDoom, Freedoom, and the mods'
    if ($answer -ne 'YES') { throw 'Installation cancelled.' }
}

function Install-GzdShortcut {
    param(
        [string]$Name,
        [string]$ScriptName,
        [string]$IconPath,
        [string]$ExtraArgs = ''
    )
    $desktop = Split-Path -Parent $PSScriptRoot
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut((Join-Path $desktop "$Name.lnk"))
    $shortcut.TargetPath = 'powershell.exe'
    $shortcut.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $PSScriptRoot $ScriptName)`""
    if ($ExtraArgs) {
        $shortcut.Arguments = $shortcut.Arguments + ' ' + $ExtraArgs
    }
    $shortcut.WorkingDirectory = $PSScriptRoot
    $shortcut.WindowStyle = 1
    $shortcut.Description = $Name
    if ($IconPath -and (Test-Path -LiteralPath $IconPath)) {
        $shortcut.IconLocation = "$IconPath,0"
    }
    $shortcut.Save()
}

function Install-GzdEngine {
    param([string]$GameDir)
    $cache = Get-GzdCacheDir
    $url = $script:GzdWindowsUrl
    $name = $script:GzdWindowsName
    $size = $script:GzdWindowsSize
    $sha = $script:GzdWindowsSha256
    try {
        $latest = Get-GzdGithubLatestAsset -ApiUrl $script:GzdLatestApi -AssetPattern 'windows\.zip$'
        if ($latest.Tag -eq $script:GzdPinnedTag) {
            Write-GzdLog "Latest GZDoom is still $($latest.Tag)."
        }
        else {
            Write-GzdLog "GitHub now lists GZDoom $($latest.Tag). Downloading that Windows zip."
            $url = $latest.Url
            $name = $latest.Name
            $size = $latest.Size
            $sha = ''
        }
    }
    catch {
        Write-GzdLog "Could not read the latest GZDoom release. Using $($script:GzdPinnedTag)."
    }
    $zip = Join-Path $cache $name
    if ($sha) {
        Get-GzdVerifiedFile -Destination $zip -Size $size -Sha256 $sha -Urls @($url)
    }
    else {
        Invoke-GzdDownload -Url $url -Destination $zip
        if ($size -gt 0 -and (Get-Item -LiteralPath $zip).Length -ne $size) {
            throw "GZDoom zip size did not match the GitHub release asset."
        }
    }
    Write-GzdLog "Extracting GZDoom into $GameDir"
    Expand-GzdZip -Zip $zip -Destination $GameDir
    if (-not (Get-GzdEngineExe $GameDir)) {
        throw 'The GZDoom zip did not contain gzdoom.exe.'
    }
}

function Install-GzdFreedoom {
    param([string]$GameDir)
    $cache = Get-GzdCacheDir
    $url = $script:GzdFdUrl
    $name = $script:GzdFdName
    $size = $script:GzdFdSize
    $sha = $script:GzdFdSha256
    try {
        $latest = Get-GzdGithubLatestAsset -ApiUrl $script:GzdFdLatestApi -AssetPattern '^freedoom-.*\.zip$'
        if ($latest.Tag -eq $script:GzdFdPinnedTag) {
            Write-GzdLog "Latest Freedoom is still $($latest.Tag)."
        }
        else {
            Write-GzdLog "GitHub now lists Freedoom $($latest.Tag). Downloading that zip."
            $url = $latest.Url
            $name = $latest.Name
            $size = $latest.Size
            $sha = ''
        }
    }
    catch {
        Write-GzdLog "Could not read the latest Freedoom release. Using $($script:GzdFdPinnedTag)."
    }
    $zip = Join-Path $cache $name
    if ($sha) {
        Get-GzdVerifiedFile -Destination $zip -Size $size -Sha256 $sha -Urls @($url)
    }
    else {
        Invoke-GzdDownload -Url $url -Destination $zip
    }
    $stage = Join-Path $cache 'freedoom-extract'
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    Expand-GzdZip -Zip $zip -Destination $stage
    $wad = Find-GzdFile -Root $stage -FileName 'freedoom2.wad'
    if (-not $wad) { throw 'The Freedoom zip did not contain freedoom2.wad.' }
    Copy-GzdIfNeeded -Source $wad -Destination (Join-Path $GameDir 'freedoom2.wad')
}

function Install-GzdAliens {
    param(
        [string]$GameDir,
        [string]$LocalZip
    )
    if (Test-GzdAliens $GameDir) {
        Write-GzdLog 'Aliens: Eradication TC is already installed.'
        return
    }
    $cache = Get-GzdCacheDir
    $zip = $null
    if ($LocalZip) {
        if (-not (Test-Path -LiteralPath $LocalZip)) { throw "Aliens zip not found: $LocalZip" }
        $zip = $LocalZip
        Write-GzdLog "Using local Aliens zip: $zip"
    }
    if (-not $zip) {
        $found = Find-GzdLocalDrop -GameDir $GameDir -Names @($script:GzdAliensZipName, 'ALIENS_ERADICATION_FIRETEAM_EDITION.zip')
        if ($found -and $found.ToLowerInvariant().EndsWith('.zip')) {
            $zip = $found
            Write-GzdLog "Found a local Aliens zip: $zip"
        }
    }
    if (-not $zip) {
        $moddb = Join-Path $cache $script:GzdAliensZipName
        try {
            Write-GzdLog 'Trying the ModDB download for Aliens: Eradication TC v2.0.'
            Invoke-GzdDownload -Url $script:GzdAliensModDbStart -Destination $moddb -UserAgent 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'
            if (Test-GzdDownload -Path $moddb -Size $script:GzdAliensZipSize -Sha256 $script:GzdAliensZipSha256 -Md5 $script:GzdAliensZipMd5) {
                $zip = $moddb
            }
            else {
                Write-GzdLog 'The ModDB file did not match the published checksum.'
                if (Test-Path -LiteralPath $moddb) { Remove-Item -LiteralPath $moddb -Force }
            }
        }
        catch {
            Write-GzdLog 'ModDB blocked the scripted download. Trying the GitHub copy of the same pk3 and wad.'
        }
    }
    if (-not $zip) {
        $github = Join-Path $cache $script:GzdAliensGithubName
        Get-GzdVerifiedFile -Destination $github -Size $script:GzdAliensGithubSize -Sha256 $script:GzdAliensGithubSha256 -Urls @($script:GzdAliensGithubUrl)
        $zip = $github
    }
    Install-GzdAliensFromZip -Zip $zip -GameDir $GameDir
}

function Install-GzdSpaceHulk {
    param(
        [string]$GameDir,
        [string]$LocalDir
    )
    if (Test-GzdSpaceHulk $GameDir) {
        Write-GzdLog 'Space Hulk: Deathwing TC is already installed.'
        return
    }
    if ($LocalDir) {
        Install-GzdSpaceHulkFromDir -SourceDir $LocalDir -GameDir $GameDir
        return
    }
    $drop = Find-GzdLocalDrop -GameDir $GameDir -Names @($script:GzdShTestName)
    if ($drop) {
        Install-GzdSpaceHulkFromDir -SourceDir (Split-Path -Parent $drop) -GameDir $GameDir
        return
    }
    $cache = Get-GzdCacheDir
    $test = Join-Path $cache $script:GzdShTestName
    $tex = Join-Path $cache $script:GzdShTexName
    try {
        Get-GzdVerifiedFile -Destination $test -Size $script:GzdShTestSize -Sha256 $script:GzdShTestSha256 -Urls @((Get-GzdDriveUrl $script:GzdShTestId))
        Get-GzdVerifiedFile -Destination $tex -Size $script:GzdShTexSize -Sha256 $script:GzdShTexSha256 -Urls @((Get-GzdDriveUrl $script:GzdShTexId))
        Copy-GzdIfNeeded -Source $test -Destination (Join-Path $GameDir $script:GzdShTestName)
        Copy-GzdIfNeeded -Source $tex -Destination (Join-Path $GameDir $script:GzdShTexName)
    }
    catch {
        Write-GzdLog $_.Exception.Message
        Write-Host @"

Space Hulk: Deathwing TC could not be downloaded automatically.
1. Open $($script:GzdShThread)
2. Download spacehulktest.pk3 and spacehulktextures.pk3
3. Put both files in $(Get-GzdDownloadsDir $GameDir)
   or pass -SpaceHulkDir with the folder that holds them
4. Run setup again

"@
        throw 'Space Hulk: Deathwing TC is missing.'
    }
}

function Install-GzdNashGore {
    param(
        [string]$GameDir,
        [string]$LocalPath
    )
    $dest = Join-Path $GameDir $script:GzdNashPk3Name
    if (Test-Path -LiteralPath $dest) {
        Write-GzdLog 'NashGore NEXT is already installed.'
        return
    }
    if ($LocalPath) {
        Install-GzdNashFromPath -Path $LocalPath -GameDir $GameDir
        return
    }
    $found = Find-GzdLocalDrop -GameDir $GameDir -Names @($script:GzdNashZipName, $script:GzdNashPk3Name)
    if ($found) {
        Install-GzdNashFromPath -Path $found -GameDir $GameDir
        return
    }
    $cache = Get-GzdCacheDir
    $zip = Join-Path $cache $script:GzdNashZipName
    try {
        Write-GzdLog 'Trying the ModDB download for NashGore NEXT.'
        Invoke-GzdDownload -Url $script:GzdNashModDbStart -Destination $zip -UserAgent 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'
        if (-not (Test-GzdDownload -Path $zip -Size $script:GzdNashZipSize -Sha256 $script:GzdNashZipSha256 -Md5 $script:GzdNashZipMd5)) {
            throw 'The NashGore NEXT zip did not match the published checksum.'
        }
        Install-GzdNashFromPath -Path $zip -GameDir $GameDir
    }
    catch {
        Write-GzdLog $_.Exception.Message
        Write-Host @"

NashGore NEXT could not be downloaded automatically. Space Hulk still runs without it.
To add it later:
1. Download nashgore_next.zip from $($script:GzdNashModDbPage)
2. Put the zip or nashgore.pk3 in $(Get-GzdDownloadsDir $GameDir)
3. Run setup again, or pass -NashGoreZip with the zip path

"@
    }
}

function Install-GzdDarkDoomZ {
    param([string]$GameDir)
    $dest = Join-Path $GameDir $script:GzdDarkPk3Name
    if (Test-Path -LiteralPath $dest) { return }
    $cache = Get-GzdCacheDir
    $pk3 = Join-Path $cache $script:GzdDarkPk3Name
    Get-GzdVerifiedFile -Destination $pk3 -Size $script:GzdDarkPk3Size -Sha256 $script:GzdDarkPk3Sha256 -Urls @($script:GzdDarkPk3Url)
    Copy-GzdIfNeeded -Source $pk3 -Destination $dest
}

if (-not (Get-Command curl.exe -ErrorAction SilentlyContinue)) {
    throw 'curl.exe is required. It is included with Windows 10 and later.'
}

if ($InstallPath) {
    $destination = [System.IO.Path]::GetFullPath($InstallPath)
}
else {
    $destination = Get-GzdDefaultGameDir
}

$needDownload = -not (Test-GzdEngine $destination)
if ($needDownload) {
    Confirm-GzdTerms
}
if (-not (Test-Path -LiteralPath $destination)) {
    New-Item -ItemType Directory -Force -Path $destination | Out-Null
}
$downloads = Get-GzdDownloadsDir $destination
if (-not (Test-Path -LiteralPath $downloads)) {
    New-Item -ItemType Directory -Force -Path $downloads | Out-Null
}

if (-not (Get-GzdEngineExe $destination)) {
    Write-GzdLog "Installing GZDoom into $destination"
    Install-GzdEngine -GameDir $destination
}
else {
    Write-GzdLog "Using existing GZDoom at $destination"
}

if (-not (Get-GzdIwad $destination)) {
    Write-GzdLog 'Downloading Freedoom Phase 2.'
    Install-GzdFreedoom -GameDir $destination
}
else {
    Write-GzdLog 'freedoom2.wad is already in the game folder.'
}

Install-GzdAliens -GameDir $destination -LocalZip $AliensZip
Install-GzdSpaceHulk -GameDir $destination -LocalDir $SpaceHulkDir
Install-GzdSquadAi -GameDir $destination | Out-Null
Install-GzdObsidian -GameDir $destination | Out-Null
Install-GzdNashGore -GameDir $destination -LocalPath $NashGoreZip
Install-GzdDarkDoomZ -GameDir $destination

foreach ($key in @($script:GzdMapPacks.Keys)) {
    Write-GzdLog "Installing map pack $($script:GzdMapPacks[$key].Title)"
    Install-GzdMapPack -Key $key -GameDir $destination
}

$envFile = Join-Path (Get-GzdConfigDir) 'local.env'
$script:LocalConf['GZD_INSTALL'] = $destination
Write-GzdLocalEnv -Path $envFile

$exe = Get-GzdEngineExe $destination
Install-GzdShortcut -Name 'Aliens Eradication' -ScriptName 'launch-aliens.ps1' -IconPath $exe
Install-GzdShortcut -Name 'Space Hulk Deathwing TC' -ScriptName 'launch-spacehulk.ps1' -IconPath $exe
Install-GzdShortcut -Name 'Space Hulk - Random Mission' -ScriptName 'launch-spacehulk.ps1' -IconPath $exe -ExtraArgs '-GenerateHulk'

Write-Host @"

Project-folder shortcuts:
  Aliens Eradication         starts the Eradication campaign on Freedoom Phase 2.
  Space Hulk Deathwing TC    opens on the main menu so you can pick a Terminator class.
  Space Hulk - Random Mission  generates a new Obsidian map and warps to MAP01.

Extra maps:
  launch-aliens.ps1 -MapPack oatb
  launch-spacehulk.ps1 -MapPack sargasso

Game folder: $destination
Log:         $script:GzdSetupLog
"@
}
catch {
    Write-GzdSetupFailure $_
    exit 1
}
finally {
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
}
