# Shared helpers for the GZDoom Space Hulk install on Windows.
# Dot-source this file. It does not download or start anything on its own.

Set-StrictMode -Version 3.0

# Latest official releases checked on 25 December 2026.
# Setup asks GitHub for the current latest tag. If that tag is still the
# one below, the pinned size and SHA-256 are required. A newer tag is
# accepted only when the zip contains gzdoom.exe or freedoom2.wad.
$script:GzdPinnedTag = 'g4.14.2'
$script:GzdWindowsUrl = 'https://github.com/ZDoom/gzdoom/releases/download/g4.14.2/gzdoom-4-14-2-windows.zip'
$script:GzdWindowsSize = [int64]21879627
$script:GzdWindowsSha256 = '6d01c5bb48610cebfa9dfd0b7705a1e20bfd56032a74484ac256d8c4e3c51bee'
$script:GzdWindowsName = 'gzdoom-4-14-2-windows.zip'
$script:GzdLatestApi = 'https://api.github.com/repos/ZDoom/gzdoom/releases/latest'

$script:GzdFdPinnedTag = 'v0.13.0'
$script:GzdFdUrl = 'https://github.com/freedoom/freedoom/releases/download/v0.13.0/freedoom-0.13.0.zip'
$script:GzdFdSize = [int64]24143781
$script:GzdFdSha256 = '3f9b264f3e3ce503b4fb7f6bdcb1f419d93c7b546f4df3e874dd878db9688f59'
$script:GzdFdName = 'freedoom-0.13.0.zip'
$script:GzdFdLatestApi = 'https://api.github.com/repos/freedoom/freedoom/releases/latest'
$script:GzdFdChecksumUrl = 'https://github.com/freedoom/freedoom/releases/download/v0.13.0/freedoom-0.13.0-CHECKSUM'

# Live thread on 25 December 2026 pointed at these Google Drive files.
# The older Dropbox links now return a deleted-file page.
$script:GzdShTestName = 'spacehulktest.pk3'
$script:GzdShTestSize = [int64]92152245
$script:GzdShTestSha256 = '185044029ac91c66536e4ef39032835810db32c782c58d614b1150d2d3f08d96'
$script:GzdShTestId = '15svCsEISs7o-ZwT4xg4HpN5oG15WORY8'
$script:GzdShTexName = 'spacehulktextures.pk3'
$script:GzdShTexSize = [int64]68292290
$script:GzdShTexSha256 = '5b620bdf46c8eb775edeaee2e4b0a834d7f92e2793fcb0ad782e2bd5eb153cf2'
$script:GzdShTexId = '1IJqGA7NSIOfkKzIPKO_0FTTyrnST9NZv'
$script:GzdShThread = 'https://forum.zdoom.org/viewtopic.php?t=73447'
$script:GzdSquadAiPk3Name = 'spacehulk_squad_ai.pk3'
$script:GzdSquadAiSourceName = 'spacehulk_squad_ai'

# Official Obsidian v20 Windows build, checked 26 December 2026.
$script:GzdObsidianUrl = 'https://github.com/obsidian-level-maker/Obsidian/releases/download/Obsidian-v20-20250522/obsidian-v20-win64.zip'
$script:GzdObsidianSha256 = 'a79bbf0f8c1080865dee6ee0d84d06ae043b23caa9636d2e6088ffa3b6842378'
$script:GzdObsidianZipName = 'obsidian-v20-win64.zip'
$script:GzdObsidianZipSize = [int64]51798145
$script:GzdGeneratedWadName = 'spacehulk_run.wad'
$script:GzdGeneratedPk3Name = 'spacehulk_run.pk3'

$script:GzdNashZipName = 'nashgore_next.zip'
$script:GzdNashZipSize = [int64]863200
$script:GzdNashZipMd5 = '192990ab3d7c34f5b17e5d769e2758a6'
$script:GzdNashZipSha256 = '9cb2199071efa195b8329000018acda3dd408571ea18a9d6234b6b60a5f0ae1e'
$script:GzdNashPk3Name = 'nashgore.pk3'
$script:GzdNashPk3Size = [int64]892632
$script:GzdNashPk3Sha256 = 'f9e500f413a31308d475a2ea46ee3ffadd23cdf354a21c07c1458d615ecd9706'
$script:GzdNashModDbPage = 'https://www.moddb.com/mods/nashgore-next/downloads/nashgore-next-v10'
$script:GzdNashModDbStart = 'https://www.moddb.com/downloads/start/268610'

$script:GzdDarkPk3Name = 'darkdoomz_v1.10.pk3'
$script:GzdDarkPk3Size = [int64]57988
$script:GzdDarkPk3Sha256 = '4d5f1977bba9534e3092e7ab4e20ff4b5b2914c70e96f1fa7113182ef4fa1838'
$script:GzdDarkPk3Url = 'https://github.com/caligari87/darkdoomz/releases/download/v1.10/darkdoomz_v1.10.pk3'

# Extra Doom II map packs from /idgames mirrors. Each zip holds one wad.
$script:GzdMapPacks = @{
    oatb = @{
        Title     = 'OOPS All TechBase'
        ZipName   = 'oatb.zip'
        WadName   = 'oatb.wad'
        Size      = [int64]4180697
        Sha256    = '331aefca59686da3bc996f88a7f1f302d6cf5dde5a7fec87d365b6122113bba2'
        Path      = 'levels/doom2/megawads/oatb.zip'
        HulkMap   = 'MAP04'
        Hulk      = $true
    }
    d2twid = @{
        Title     = 'Doom II The Way Id Did'
        ZipName   = 'd2twid.zip'
        WadName   = 'D2TWID.wad'
        Size      = [int64]1964344
        Sha256    = 'e5ef240143640e537ab5b47239967ec9e70ba84a314ee40d3a2acb66757aed32'
        Path      = 'levels/doom2/megawads/d2twid.zip'
        HulkMap   = 'MAP04'
        Hulk      = $true
    }
    doomedinspace = @{
        Title     = 'Doomed in SPACE'
        ZipName   = 'd_space_v2.zip'
        WadName   = 'd_space_v2.wad'
        Size      = [int64]7233028
        Sha256    = 'ab50aa5c80c96894a37ed8856f691585e2ac150d5b68d7d06160b58401900b7b'
        Path      = 'levels/doom2/Ports/d-f/d_space_v2.zip'
        HulkMap   = 'MAP04'
        Hulk      = $true
    }
    sargasso = @{
        Title     = 'Sargasso'
        ZipName   = 'sargasso.zip'
        WadName   = 'sargasso.wad'
        Size      = [int64]6344082
        Sha256    = '3305350dfd5db4187a6188e38fc49fca9aa646d25aeac5b9785c986d0c91c0d1'
        Path      = 'levels/doom2/Ports/s-u/sargasso.zip'
        HulkMap   = 'MAP04'
        Hulk      = $true
    }
}

$script:GzdIdgamesMirrors = @(
    'https://ftp.fu-berlin.de/pc/games/idgames/'
    'https://www.gamers.org/pub/idgames/'
    'https://mirrors.lug.mtu.edu/idgames/'
)

$script:LocalConf = @{}

function Get-GzdProjectRoot {
    if ($env:GZD_PROJECT_ROOT) { return $env:GZD_PROJECT_ROOT }
    $here = Split-Path -Parent $PSScriptRoot
    if (Test-Path -LiteralPath (Join-Path $here 'windows\setup.ps1')) { return $here }
    $parent = Split-Path -Parent $here
    if (Test-Path -LiteralPath (Join-Path $parent 'windows\setup.ps1')) { return $parent }
    return $here
}

function Get-GzdConfigDir {
    if ($env:GZD_CONFIG_DIR) { return $env:GZD_CONFIG_DIR }
    return (Join-Path (Get-GzdProjectRoot) 'config')
}

function Get-GzdDefaultGameDir {
    if ($env:GZD_GAME_DIR) { return $env:GZD_GAME_DIR }
    return (Join-Path (Get-GzdProjectRoot) 'game')
}

function Get-GzdCacheDir {
    if ($env:GZD_CACHE_DIR) { return $env:GZD_CACHE_DIR }
    return (Join-Path (Get-GzdProjectRoot) 'cache')
}

function Get-GzdDownloadsDir {
    param([string]$GameDir)
    if (-not $GameDir) { $GameDir = Get-GzdDefaultGameDir }
    return (Join-Path $GameDir 'downloads')
}

function Write-GzdLog {
    param([string]$Message)
    Write-Host $Message
}

function Read-GzdConfFile {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][hashtable]$Target
    )
    if (-not (Test-Path -LiteralPath $Path)) { throw "Missing $Path" }
    foreach ($line in Get-Content -LiteralPath $Path) {
        $trimmed = $line.TrimEnd("`r")
        if ($trimmed -match '^\s*#' -or $trimmed -match '^\s*$') { continue }
        $eq = $trimmed.IndexOf('=')
        if ($eq -lt 1) { continue }
        $key = $trimmed.Substring(0, $eq).Trim()
        $val = $trimmed.Substring($eq + 1)
        $Target[$key] = $val
    }
}

function Get-GzdLocalValue {
    param([string]$Key, [string]$Default = '')
    if ($script:LocalConf.ContainsKey($Key)) { return [string]$script:LocalConf[$Key] }
    return $Default
}

function Get-GzdSavedInstall {
    $fallback = Get-GzdDefaultGameDir
    $envFile = Join-Path (Get-GzdConfigDir) 'local.env'
    if (Test-Path -LiteralPath $envFile) {
        Read-GzdConfFile -Path $envFile -Target $script:LocalConf
    }
    $saved = Get-GzdLocalValue 'GZD_INSTALL'
    if ($saved) { return $saved }
    return $fallback
}

function Write-GzdLocalEnv {
    param([Parameter(Mandatory = $true)][string]$Path)
    $dir = Split-Path -Parent $Path
    if ($dir -and -not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }
    $lines = @(
        '# Generated by gzdoom setup. Do not commit this file.'
        ('GZD_INSTALL={0}' -f (Get-GzdLocalValue 'GZD_INSTALL'))
    )
    Set-Content -LiteralPath $Path -Value $lines -Encoding ascii
}

function Get-GzdFileHashHex {
    param(
        [string]$Path,
        [string]$Algorithm = 'SHA256'
    )
    return (Get-FileHash -LiteralPath $Path -Algorithm $Algorithm).Hash.ToLowerInvariant()
}

function Test-GzdDownload {
    param(
        [string]$Path,
        [int64]$Size,
        [string]$Sha256,
        [string]$Md5 = ''
    )
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    if ($Size -gt 0 -and (Get-Item -LiteralPath $Path).Length -ne $Size) { return $false }
    if ($Sha256 -and (Get-GzdFileHashHex -Path $Path) -ne $Sha256.ToLowerInvariant()) { return $false }
    if ($Md5 -and (Get-GzdFileHashHex -Path $Path -Algorithm MD5) -ne $Md5.ToLowerInvariant()) { return $false }
    return $true
}

function Test-GzdLooksLikeHtml {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    $fs = [System.IO.File]::OpenRead($Path)
    try {
        $buf = New-Object byte[] 64
        $n = $fs.Read($buf, 0, $buf.Length)
        if ($n -le 0) { return $false }
        $text = [System.Text.Encoding]::ASCII.GetString($buf, 0, $n).TrimStart()
        return ($text.StartsWith('<!') -or $text.StartsWith('<html') -or $text.StartsWith('<HTML'))
    }
    finally {
        $fs.Dispose()
    }
}

function Invoke-GzdDownload {
    param(
        [string]$Url,
        [string]$Destination,
        [string]$UserAgent = 'gzdoom'
    )
    $dir = Split-Path -Parent $Destination
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }
    $partial = "$Destination.partial"
    Write-GzdLog "Downloading $Url"
    & curl.exe -fL --retry 4 --retry-delay 2 -A $UserAgent -o $partial $Url
    if ($LASTEXITCODE -ne 0) {
        if (Test-Path -LiteralPath $partial) { Remove-Item -LiteralPath $partial -Force }
        throw "Download failed: $Url"
    }
    if (Test-GzdLooksLikeHtml $partial) {
        Remove-Item -LiteralPath $partial -Force
        throw "Download returned a web page instead of a file: $Url"
    }
    Move-Item -LiteralPath $partial -Destination $Destination -Force
}

function Get-GzdVerifiedFile {
    param(
        [string]$Destination,
        [int64]$Size,
        [string]$Sha256,
        [string[]]$Urls,
        [string]$Md5 = ''
    )
    if (Test-GzdDownload -Path $Destination -Size $Size -Sha256 $Sha256 -Md5 $Md5) {
        Write-GzdLog "Using cached $(Split-Path -Leaf $Destination)"
        return
    }
    if (Test-Path -LiteralPath $Destination) { Remove-Item -LiteralPath $Destination -Force }
    $lastError = ''
    foreach ($url in $Urls) {
        try {
            Invoke-GzdDownload -Url $url -Destination $Destination
            if (Test-GzdDownload -Path $Destination -Size $Size -Sha256 $Sha256 -Md5 $Md5) { return }
            Write-GzdLog 'That copy failed the checksum. Not using it.'
            $lastError = "Checksum failed for $url"
        }
        catch {
            Write-GzdLog $_.Exception.Message
            $lastError = $_.Exception.Message
        }
        if (Test-Path -LiteralPath $Destination) { Remove-Item -LiteralPath $Destination -Force }
    }
    throw "Could not download $(Split-Path -Leaf $Destination). $lastError"
}

function Get-GzdDriveUrl {
    param([string]$FileId)
    return "https://drive.usercontent.google.com/download?id=${FileId}&export=download&confirm=t"
}

function Get-GzdGithubLatestAsset {
    param(
        [string]$ApiUrl,
        [string]$AssetPattern
    )
    $tmp = Join-Path (Get-GzdCacheDir) 'github-latest.json'
    Invoke-GzdDownload -Url $ApiUrl -Destination $tmp -UserAgent 'gzdoom'
    $json = Get-Content -LiteralPath $tmp -Raw | ConvertFrom-Json
    $tag = [string]$json.tag_name
    $asset = $null
    foreach ($item in @($json.assets)) {
        if ([string]$item.name -match $AssetPattern) {
            $asset = $item
            break
        }
    }
    if (-not $asset) { throw "Latest GitHub release $tag did not contain an asset matching $AssetPattern" }
    return @{
        Tag  = $tag
        Name = [string]$asset.name
        Url  = [string]$asset.browser_download_url
        Size = [int64]$asset.size
    }
}

function Test-GzdZipEntryName {
    param([string]$Name)
    $slash = $Name.Replace('\', '/')
    if (-not $slash) { return $true }
    if ($slash.StartsWith('/')) { return $false }
    foreach ($part in ($slash -split '/')) {
        if ($part -eq '..') { return $false }
    }
    return $true
}

function Expand-GzdZip {
    param(
        [Parameter(Mandatory = $true)][string]$Zip,
        [Parameter(Mandatory = $true)][string]$Destination
    )
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    if (-not (Test-Path -LiteralPath $Destination)) {
        New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    }
    $sep = [string][System.IO.Path]::DirectorySeparatorChar
    $root = [System.IO.Path]::GetFullPath($Destination)
    $rootPrefix = $root.TrimEnd('\', '/') + $sep
    $archive = [System.IO.Compression.ZipFile]::OpenRead($Zip)
    try {
        foreach ($entry in $archive.Entries) {
            $name = $entry.FullName
            if (-not (Test-GzdZipEntryName $name)) {
                throw "Archive path escapes the folder: $name"
            }
            $relative = $name.Replace('/', $sep).Replace('\', $sep)
            if (-not $relative -or $relative.EndsWith($sep)) {
                $dirOnly = Join-Path $Destination $relative.TrimEnd('\', '/')
                if ($dirOnly -and -not (Test-Path -LiteralPath $dirOnly)) {
                    New-Item -ItemType Directory -Force -Path $dirOnly | Out-Null
                }
                continue
            }
            $dest = Join-Path $Destination $relative
            $full = [System.IO.Path]::GetFullPath($dest)
            if (-not $full.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
                throw "Archive path escapes the folder: $name"
            }
            $parent = Split-Path -Parent $full
            if ($parent -and -not (Test-Path -LiteralPath $parent)) {
                New-Item -ItemType Directory -Force -Path $parent | Out-Null
            }
            [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $full, $true)
        }
    }
    finally {
        $archive.Dispose()
    }
}

function Find-GzdFile {
    param(
        [string]$Root,
        [string]$FileName
    )
    if (-not $Root -or -not (Test-Path -LiteralPath $Root)) { return $null }
    $direct = Join-Path $Root $FileName
    if (Test-Path -LiteralPath $direct) { return $direct }
    $found = Get-ChildItem -LiteralPath $Root -Filter $FileName -Recurse -File -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($found) { return $found.FullName }
    return $null
}

function Get-GzdEngineExe {
    param([string]$GameDir)
    if (-not $GameDir) { return $null }
    $exe = Join-Path $GameDir 'gzdoom.exe'
    if (Test-Path -LiteralPath $exe) { return $exe }
    return $null
}

function Get-GzdIwad {
    param([string]$GameDir)
    $wad = Join-Path $GameDir 'freedoom2.wad'
    if (Test-Path -LiteralPath $wad) { return $wad }
    return $null
}

function Test-GzdEngine {
    param([string]$GameDir)
    return [bool]((Get-GzdEngineExe $GameDir) -and (Get-GzdIwad $GameDir))
}

function Test-GzdSpaceHulk {
    param([string]$GameDir)
    $test = Join-Path $GameDir $script:GzdShTestName
    $tex = Join-Path $GameDir $script:GzdShTexName
    return ((Test-Path -LiteralPath $test) -and (Test-Path -LiteralPath $tex))
}

function Get-GzdUserDownloads {
    $candidates = New-Object System.Collections.Generic.List[string]
    $profile = [Environment]::GetFolderPath('UserProfile')
    if ($profile) { $candidates.Add((Join-Path $profile 'Downloads')) }
    if ($env:USERPROFILE) { $candidates.Add((Join-Path $env:USERPROFILE 'Downloads')) }
    return @($candidates | Select-Object -Unique)
}

function Find-GzdLocalDrop {
    param(
        [string]$GameDir,
        [string[]]$Names
    )
    $roots = New-Object System.Collections.Generic.List[string]
    $roots.Add((Get-GzdDownloadsDir $GameDir))
    $roots.Add((Get-GzdCacheDir))
    foreach ($dl in Get-GzdUserDownloads) { $roots.Add($dl) }
    foreach ($root in $roots) {
        foreach ($name in $Names) {
            $hit = Find-GzdFile -Root $root -FileName $name
            if ($hit) { return $hit }
        }
    }
    return $null
}

function Copy-GzdIfNeeded {
    param(
        [string]$Source,
        [string]$Destination
    )
    $destDir = Split-Path -Parent $Destination
    if (-not (Test-Path -LiteralPath $destDir)) {
        New-Item -ItemType Directory -Force -Path $destDir | Out-Null
    }
    if ((Test-Path -LiteralPath $Destination) -and ((Get-Item -LiteralPath $Destination).Length -eq (Get-Item -LiteralPath $Source).Length)) {
        if ((Get-GzdFileHashHex $Destination) -eq (Get-GzdFileHashHex $Source)) { return }
    }
    Copy-Item -LiteralPath $Source -Destination $Destination -Force
}

function Install-GzdSpaceHulkFromDir {
    param(
        [string]$SourceDir,
        [string]$GameDir
    )
    $test = Find-GzdFile -Root $SourceDir -FileName $script:GzdShTestName
    $tex = Find-GzdFile -Root $SourceDir -FileName $script:GzdShTexName
    if (-not $test -or -not $tex) {
        throw "$SourceDir does not contain $($script:GzdShTestName) and $($script:GzdShTexName)."
    }
    if ((Get-GzdFileHashHex $test) -ne $script:GzdShTestSha256) {
        throw "$($script:GzdShTestName) did not match the checksum from the current thread files."
    }
    if ((Get-GzdFileHashHex $tex) -ne $script:GzdShTexSha256) {
        throw "$($script:GzdShTexName) did not match the checksum from the current thread files."
    }
    Copy-GzdIfNeeded -Source $test -Destination (Join-Path $GameDir $script:GzdShTestName)
    Copy-GzdIfNeeded -Source $tex -Destination (Join-Path $GameDir $script:GzdShTexName)
}

function Install-GzdNashFromPath {
    param(
        [string]$Path,
        [string]$GameDir
    )
    $dest = Join-Path $GameDir $script:GzdNashPk3Name
    if ($Path.ToLowerInvariant().EndsWith('.pk3')) {
        if ((Get-GzdFileHashHex $Path) -ne $script:GzdNashPk3Sha256) {
            throw "$($script:GzdNashPk3Name) did not match the NashGore NEXT checksum."
        }
        Copy-GzdIfNeeded -Source $Path -Destination $dest
        return
    }
    $stage = Join-Path (Get-GzdCacheDir) 'nashgore-extract'
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    Expand-GzdZip -Zip $Path -Destination $stage
    $pk3 = Find-GzdFile -Root $stage -FileName $script:GzdNashPk3Name
    if (-not $pk3) { throw "The NashGore zip did not contain $($script:GzdNashPk3Name)." }
    if ((Get-GzdFileHashHex $pk3) -ne $script:GzdNashPk3Sha256) {
        throw "$($script:GzdNashPk3Name) did not match the NashGore NEXT checksum."
    }
    Copy-GzdIfNeeded -Source $pk3 -Destination $dest
}

function Get-GzdIdgamesUrls {
    param([string]$RelativePath)
    $urls = @()
    foreach ($mirror in $script:GzdIdgamesMirrors) {
        $urls += ($mirror.TrimEnd('/') + '/' + $RelativePath.TrimStart('/'))
    }
    return $urls
}

function Install-GzdMapPack {
    param(
        [string]$Key,
        [string]$GameDir
    )
    $pack = $script:GzdMapPacks[$Key]
    $mapsDir = Join-Path $GameDir 'maps'
    $wadDest = Join-Path $mapsDir $pack.WadName
    if ((Test-Path -LiteralPath $wadDest) -and ((Get-Item -LiteralPath $wadDest).Length -gt 0)) {
        Write-GzdLog "Map pack already present: $($pack.Title)"
        return
    }
    $cache = Get-GzdCacheDir
    $zip = Join-Path $cache $pack.ZipName
    Get-GzdVerifiedFile -Destination $zip -Size $pack.Size -Sha256 $pack.Sha256 -Urls (Get-GzdIdgamesUrls $pack.Path)
    $stage = Join-Path $cache ("extract-" + $Key)
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    Expand-GzdZip -Zip $zip -Destination $stage
    $wad = Find-GzdFile -Root $stage -FileName $pack.WadName
    if (-not $wad) { throw "$($pack.ZipName) did not contain $($pack.WadName)." }
    if (-not (Test-Path -LiteralPath $mapsDir)) {
        New-Item -ItemType Directory -Force -Path $mapsDir | Out-Null
    }
    Copy-GzdIfNeeded -Source $wad -Destination $wadDest
}

function Get-GzdSquadAiSourceDir {
    return (Join-Path (Join-Path (Get-GzdProjectRoot) 'mods') $script:GzdSquadAiSourceName)
}

function Get-GzdSquadAiPk3Path {
    param([string]$GameDir)
    if (-not $GameDir) { $GameDir = Get-GzdDefaultGameDir }
    return (Join-Path (Join-Path $GameDir 'mods') $script:GzdSquadAiPk3Name)
}

function Get-GzdSquadAiSourceFiles {
    $src = Get-GzdSquadAiSourceDir
    if (-not (Test-Path -LiteralPath $src)) { return @() }
    return @(Get-ChildItem -LiteralPath $src -Recurse -File | Sort-Object FullName)
}

function Test-GzdSquadAiNeedsPack {
    param([string]$GameDir)
    $dest = Get-GzdSquadAiPk3Path $GameDir
    $files = @(Get-GzdSquadAiSourceFiles)
    if ($files.Count -lt 1) { return $false }
    if (-not (Test-Path -LiteralPath $dest)) { return $true }
    $packed = (Get-Item -LiteralPath $dest).LastWriteTimeUtc
    foreach ($file in $files) {
        if ($file.LastWriteTimeUtc -gt $packed) { return $true }
    }
    return $false
}

function Test-GzdSquadAiPk3Layout {
    param([string]$Pk3)
    if (-not (Test-Path -LiteralPath $Pk3)) { return $false }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [System.IO.Compression.ZipFile]::OpenRead($Pk3)
    try {
        $names = New-Object System.Collections.Generic.List[string]
        foreach ($entry in $archive.Entries) {
            $name = $entry.FullName.Replace('\', '/')
            if (-not $name -or $name.EndsWith('/')) { continue }
            if ($name.StartsWith('/') -or $name.Contains('..')) { return $false }
            if ($name.StartsWith("$($script:GzdSquadAiSourceName)/")) { return $false }
            $names.Add($name)
        }
        foreach ($need in @('zscript.txt', 'mapinfo.txt', 'keyconf.txt', 'cvarinfo.txt', 'SNDINFO', 'zscript/classes.zs', 'zscript/tools.zs', 'zscript/squad_ai.zs', 'zscript/hud.zs', 'zscript/mission.zs', 'zscript/safe_terminators.zs', 'sounds/vox/syl_a.wav', 'sounds/auspex_ping.wav')) {
            if (-not ($names -contains $need)) { return $false }
        }
        return $true
    }
    finally {
        $archive.Dispose()
    }
}

function Install-GzdSquadAi {
    param([string]$GameDir)
    $src = Get-GzdSquadAiSourceDir
    if (-not (Test-Path -LiteralPath $src)) {
        throw "Squad AI source is missing: $src"
    }
    $files = @(Get-GzdSquadAiSourceFiles)
    if ($files.Count -lt 1) {
        throw "Squad AI source folder is empty: $src"
    }
    $dest = Get-GzdSquadAiPk3Path $GameDir
    if (-not (Test-GzdSquadAiNeedsPack $GameDir) -and (Test-GzdSquadAiPk3Layout $dest)) {
        return $dest
    }
    $modsDir = Split-Path -Parent $dest
    if (-not (Test-Path -LiteralPath $modsDir)) {
        New-Item -ItemType Directory -Force -Path $modsDir | Out-Null
    }
    $cache = Get-GzdCacheDir
    if (-not (Test-Path -LiteralPath $cache)) {
        New-Item -ItemType Directory -Force -Path $cache | Out-Null
    }
    $zip = Join-Path $cache 'spacehulk_squad_ai.zip'
    if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
    if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Force }
    Compress-Archive -Path (Join-Path $src '*') -DestinationPath $zip -Force
    Move-Item -LiteralPath $zip -Destination $dest -Force
    if (-not (Test-GzdSquadAiPk3Layout $dest)) {
        throw "Packed $($script:GzdSquadAiPk3Name) did not keep zscript.txt and the other lumps at the archive root."
    }
    Write-GzdLog "Packed $($script:GzdSquadAiPk3Name)"
    return $dest
}

function Get-GzdLaunchFiles {
    param(
        [string]$GameDir,
        [ValidateSet('spacehulk')][string]$Mode,
        [string]$MapPack = '',
        [string[]]$Extras = @()
    )
    $files = New-Object System.Collections.Generic.List[string]
    $warp = ''
    if (-not $MapPack) { $MapPack = 'testhulk' }
    $test = Join-Path $GameDir $script:GzdShTestName
    $tex = Join-Path $GameDir $script:GzdShTexName
    if (-not (Test-Path -LiteralPath $test) -or -not (Test-Path -LiteralPath $tex)) {
        throw "Space Hulk Deathwing TC is not installed. Run windows\setup.ps1, or pass -SpaceHulkDir after placing the two pk3 files."
    }
    $files.Add($test)
    $skipSquad = $false
    foreach ($extra in $Extras) {
        if ($extra -eq 'nosquadai') { $skipSquad = $true }
    }
    if (-not $skipSquad) {
        $squad = Install-GzdSquadAi -GameDir $GameDir
        $files.Add($squad)
    }
    $files.Add($tex)
    $nash = Join-Path $GameDir $script:GzdNashPk3Name
    $skipNash = $false
    foreach ($extra in $Extras) {
        if ($extra -eq 'nonashgore') { $skipNash = $true }
    }
    if (-not $skipNash -and (Test-Path -LiteralPath $nash)) {
        $files.Add($nash)
    }
    if ($MapPack -eq 'testhulk') {
        $warp = 'MAP03'
    }
    elseif ($MapPack -eq 'freedoom2') {
        $warp = 'MAP01'
    }
    elseif ($MapPack -eq 'generated') {
        $wad = Get-GzdGeneratedMapPath $GameDir
        if (-not $wad) { throw "Generated Space Hulk map is missing. Run launch-spacehulk.ps1 -GenerateHulk." }
        $files.Add($wad)
        $warp = 'MAP01'
    }
    else {
        if (-not $script:GzdMapPacks.ContainsKey($MapPack)) { throw "Unknown map pack: $MapPack" }
        $pack = $script:GzdMapPacks[$MapPack]
        if (-not $pack.Hulk) { throw "$($pack.Title) is not wired for Space Hulk Deathwing TC." }
        $wad = Join-Path (Join-Path $GameDir 'maps') $pack.WadName
        if (-not (Test-Path -LiteralPath $wad)) { throw "$($pack.Title) is not installed. Run windows\setup.ps1." }
        $files.Add($wad)
        $warp = [string]$pack.HulkMap
    }
    foreach ($extra in $Extras) {
        if ($extra -eq 'darkdoomz') {
            $ddz = Join-Path $GameDir $script:GzdDarkPk3Name
            if (-not (Test-Path -LiteralPath $ddz)) { throw "DarkDoomZ is not installed. Run windows\setup.ps1." }
            $files.Add($ddz)
        }
    }
    return @{
        Files = @($files)
        Warp  = $warp
    }
}

function Get-GzdLaunchArgs {
    param(
        [string]$GameDir,
        [ValidateSet('spacehulk')][string]$Mode,
        [string]$MapPack = '',
        [string[]]$Extras = @(),
        [int]$MissionMode = 0,
        [int]$SwarmLevel = 2,
        [int]$ForceType = 0,
        [int]$EnemyFaction = 0,
        [int]$ReqPerk = 0,
        [int]$OperationStages = 1,
        [int]$CampaignSector = 0,
        [int]$PowerOutages = 1,
        [int]$Chapter = 0,
        [int]$Loadout = 0,
        [ValidateRange(0, 5)]
        [int]$MeleeLoadout = 0,
        [int]$GuardAllies = 0,
        [int]$DynamicEvents = 1,
        [ValidateRange(0, 4)]
        [int]$Mutator = 0,
        [ValidateRange(1, 5)]
        [int]$SquadSize = 3,
        [ValidateRange(0, 2)]
        [int]$SquadStance = 0,
        [bool]$AiDirector = $true,
        [ValidateRange(0, 1)]
        [int]$BossIntensity = 0,
        [string]$VetRanks = '',
        [string]$LogFile = '',
        [string]$PlayerClass = 'Tactical Terminator',
        [string]$EngineLog = '',
        [string[]]$OverlayFiles = @(),
        [string[]]$ExtraSets = @()
    )
    $iwad = Get-GzdIwad $GameDir
    if (-not $iwad) { throw "freedoom2.wad is missing from $GameDir. Run windows\setup.ps1." }
    $plan = Get-GzdLaunchFiles -GameDir $GameDir -Mode $Mode -MapPack $MapPack -Extras $Extras
    $args = New-Object System.Collections.Generic.List[string]
    $args.Add('-iwad')
    $args.Add($iwad)
    $args.Add('-file')
    foreach ($file in $plan.Files) { $args.Add($file) }
    foreach ($ov in $OverlayFiles) { if ($ov) { $args.Add($ov) } }
    $args.Add('+set')
    $args.Add('freelook')
    $args.Add('1')
    $args.Add('+set')
    $args.Add('gl_lightmode')
    $args.Add('1')
    $args.Add('+set')
    $args.Add('r_dynlights')
    $args.Add('1')
    $args.Add('+set')
    $args.Add('snd_efx')
    $args.Add('0')
    if ($Mode -eq 'spacehulk') {
        $args.Add('+set')
        $args.Add('show_obituaries')
        $args.Add('0')
        $args.Add('+set')
        $args.Add('con_notifylines')
        $args.Add('0')
        # Always pass explicit sh_mission_mode & sh_swarm_level so a stale persisted
        # value in uzdoom.ini never overrides the chosen launcher/shortcut settings.
        $args.Add('+set')
        $args.Add('sh_mission_mode')
        $args.Add([string]$MissionMode)
        $args.Add('+set')
        $args.Add('sh_swarm_level')
        $args.Add([string]$SwarmLevel)
        $args.Add('+set')
        $args.Add('sh_force_type')
        $args.Add([string]$ForceType)
        $args.Add('+set')
        $args.Add('sh_enemy_faction')
        $args.Add([string]$EnemyFaction)
        $args.Add('+set')
        $args.Add('sh_req_perk')
        $args.Add([string]$ReqPerk)
        $args.Add('+set')
        $args.Add('sh_operation_stages')
        $args.Add([string]$OperationStages)
        $args.Add('+set')
        $args.Add('sh_campaign_sector')
        $args.Add([string]$CampaignSector)
        $args.Add('+set')
        $args.Add('sh_power_outages')
        $args.Add([string]$PowerOutages)
        $args.Add('+set')
        $args.Add('sh_chapter')
        $args.Add([string]$Chapter)
        $args.Add('+set')
        $args.Add('sh_loadout')
        $args.Add([string]$Loadout)
        $args.Add('+set')
        $args.Add('sh_melee_loadout')
        $args.Add([string]([Math]::Max(0, [Math]::Min(5, $MeleeLoadout))))
        $args.Add('+set')
        $args.Add('sh_guard_allies')
        $args.Add([string]$GuardAllies)
        $args.Add('+set')
        $args.Add('sh_dynamic_events')
        $args.Add([string]$DynamicEvents)
        $args.Add('+set')
        $args.Add('sh_mutator')
        $args.Add([string]([Math]::Max(0, [Math]::Min(4, $Mutator))))
        $args.Add('+set')
        $args.Add('sh_squad_size')
        $args.Add([string]([Math]::Max(1, [Math]::Min(5, $SquadSize))))
        $args.Add('+set')
        $args.Add('sh_squad_stance')
        $args.Add([string]([Math]::Max(0, [Math]::Min(2, $SquadStance))))
        $args.Add('+set')
        $args.Add('sh_ai_director')
        $args.Add($(if ($AiDirector) { '1' } else { '0' }))
        $args.Add('+set')
        $args.Add('sh_boss_intensity')
        $args.Add([string]([Math]::Max(0, [Math]::Min(1, $BossIntensity))))
        $args.Add('+set')
        $args.Add('sh_vet_ranks')
        $args.Add($(if ($VetRanks) { [string]$VetRanks } else { 'none' }))
        $pcName = Resolve-SHPlayerClass -Name $PlayerClass
        $args.Add('+set')
        $args.Add('playerclass')
        $args.Add($pcName)
        if ($LogFile -or $EngineLog) {
            $args.Add('-stdout')
        }
    }
    foreach ($s in $ExtraSets) { $args.Add($s) }
    if ($plan.Warp) {
        $args.Add('+map')
        $args.Add($plan.Warp)
    }
    return @($args)
}

function Get-GzdObsidianDir {
    param([string]$GameDir)
    if (-not $GameDir) { $GameDir = Get-GzdDefaultGameDir }
    return (Join-Path (Join-Path $GameDir 'tools') 'obsidian')
}

function Get-GzdObsidianExe {
    param([string]$GameDir)
    $exe = Join-Path (Get-GzdObsidianDir $GameDir) 'obsidian.exe'
    if (Test-Path -LiteralPath $exe) { return $exe }
    return $null
}

function Get-GzdObsidianConfigPath {
    return (Join-Path (Get-GzdConfigDir) 'obsidian-spacehulk.txt')
}

function Get-GzdGeneratedDir {
    param([string]$GameDir)
    if (-not $GameDir) { $GameDir = Get-GzdDefaultGameDir }
    return (Join-Path (Join-Path $GameDir 'maps') 'generated')
}

function Get-GzdGeneratedWadPath {
    param([string]$GameDir)
    return (Join-Path (Get-GzdGeneratedDir $GameDir) $script:GzdGeneratedWadName)
}

function Get-GzdGeneratedPk3Path {
    param([string]$GameDir)
    return (Join-Path (Get-GzdGeneratedDir $GameDir) $script:GzdGeneratedPk3Name)
}

function Get-GzdGeneratedMapPath {
    param([string]$GameDir)
    $wad = Get-GzdGeneratedWadPath $GameDir
    if (Test-Path -LiteralPath $wad) { return $wad }
    $pk3 = Get-GzdGeneratedPk3Path $GameDir
    if (Test-Path -LiteralPath $pk3) { return $pk3 }
    return $null
}

function Install-GzdObsidian {
    param([string]$GameDir)
    $dest = Get-GzdObsidianDir $GameDir
    $exe = Join-Path $dest 'obsidian.exe'
    if (Test-Path -LiteralPath $exe) {
        Write-GzdLog 'Obsidian v20 is already installed.'
        return $exe
    }
    $cache = Get-GzdCacheDir
    $zip = Join-Path $cache $script:GzdObsidianZipName
    Get-GzdVerifiedFile -Destination $zip -Size $script:GzdObsidianZipSize -Sha256 $script:GzdObsidianSha256 -Urls @($script:GzdObsidianUrl)
    if (Test-Path -LiteralPath $dest) {
        Remove-Item -LiteralPath $dest -Recurse -Force
    }
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    Expand-GzdZip -Zip $zip -Destination $dest
    if (-not (Test-Path -LiteralPath $exe)) {
        $found = Find-GzdFile -Root $dest -FileName 'obsidian.exe'
        if ($found) {
            $exe = $found
        }
    }
    if (-not (Test-Path -LiteralPath $exe)) {
        throw 'The Obsidian zip did not contain obsidian.exe.'
    }
    Write-GzdLog "Extracted Obsidian into $dest"
    return $exe
}

function Get-GzdArchitecturePresets {
    return [ordered]@{
        'Space Hulk Corridors' = @{
            theme                       = 'tech'
            float_size                  = '26'
            hallways                    = 'heaps'
            doors                       = 'some'
            big_rooms                   = 'few'
            sub_rooms                   = 'some'
            room_size_multiplier        = '0.5'
            room_area_multiplier        = '1.5'
            room_heights                = 'tall-ish'
            steepness                   = 'some'
            beams                       = 'some'
            float_overall_lighting_mult = '0.50'
            float_minimum_brightness    = '28'
            float_maximum_brightness    = '92'
        }
        'Darktide Cathedral' = @{
            theme                       = 'hell'
            float_size                  = '26'
            hallways                    = 'more'
            doors                       = 'some'
            big_rooms                   = 'some'
            sub_rooms                   = 'more'
            room_size_multiplier        = '0.75'
            room_area_multiplier        = '1.6'
            room_heights                = 'tall'
            steepness                   = 'some'
            beams                       = 'heaps'
            float_overall_lighting_mult = '0.50'
            float_minimum_brightness    = '22'
            float_maximum_brightness    = '96'
        }
        'Reactor Vertical' = @{
            theme                       = 'tech'
            float_size                  = '26'
            hallways                    = 'more'
            doors                       = 'some'
            windows                     = 'some'
            liquids                     = 'some'
            big_rooms                   = 'some'
            sub_rooms                   = 'some'
            room_size_multiplier        = '0.6'
            room_area_multiplier        = '1.5'
            room_heights                = 'tall'
            steepness                   = 'heaps'
            beams                       = 'heaps'
            float_overall_lighting_mult = '0.56'
            float_minimum_brightness    = '34'
            float_maximum_brightness    = '118'
        }
        'Mixed Hulk' = @{
            theme                       = 'mostly_tech'
            float_size                  = '26'
            hallways                    = 'more'
            doors                       = 'some'
            big_rooms                   = 'some'
            sub_rooms                   = 'some'
            room_size_multiplier        = '0.65'
            room_area_multiplier        = '1.5'
            room_heights                = 'tall-ish'
            steepness                   = 'some'
            beams                       = 'some'
            float_overall_lighting_mult = '0.50'
            float_minimum_brightness    = '30'
            float_maximum_brightness    = '102'
        }
        'Hive Underdeck' = @{
            theme                       = 'urban'
            float_size                  = '32'
            hallways                    = 'some'
            doors                       = 'some'
            big_rooms                   = 'more'
            sub_rooms                   = 'some'
            liquids                     = 'some'
            cages                       = 'some'
            room_size_multiplier        = '1.15'
            room_area_multiplier        = '2.2'
            room_heights                = 'tall'
            steepness                   = 'some'
            beams                       = 'more'
            float_overall_lighting_mult = '0.50'
            float_minimum_brightness    = '24'
            float_maximum_brightness    = '88'
        }
        'Landing Bay' = @{
            theme                       = 'tech'
            float_size                  = '34'
            hallways                    = 'few'
            doors                       = 'few'
            outdoors                    = 'some'
            big_rooms                   = 'heaps'
            sub_rooms                   = 'few'
            room_size_multiplier        = '1.35'
            room_area_multiplier        = '2.6'
            room_heights                = 'tall'
            steepness                   = 'few'
            beams                       = 'some'
            float_overall_lighting_mult = '0.68'
            float_minimum_brightness    = '44'
            float_maximum_brightness    = '128'
        }
        'Cathedral Nave' = @{
            theme                       = 'hell'
            float_size                  = '34'
            hallways                    = 'some'
            doors                       = 'some'
            big_rooms                   = 'heaps'
            sub_rooms                   = 'more'
            symmetry                    = 'more'
            windows                     = 'some'
            room_size_multiplier        = '1.25'
            room_area_multiplier        = '2.4'
            room_heights                = 'tall'
            steepness                   = 'some'
            beams                       = 'heaps'
            float_overall_lighting_mult = '0.50'
            float_minimum_brightness    = '28'
            float_maximum_brightness    = '104'
        }
        # --- Obsidian Biome Pack (new 40k biomes) ---
        # NOTE: Obsidian v20 style options accept none/rare/few/less/some/more/heaps/mixed.
        # 'lots' is not a valid value (style_sel falls back to 'some'), so 'more' is used
        # wherever a biome calls for "lots".
        'Sump & Coolant Tunnels' = @{
            theme                       = 'urban'
            float_size                  = '34'
            hallways                    = 'more'
            doors                       = 'some'
            caves                       = 'more'
            liquids                     = 'heaps'
            big_rooms                   = 'some'
            sub_rooms                   = 'more'
            room_size_consistency       = 'mixed'
            room_size_multiplier        = '0.95'
            room_area_multiplier        = '2.0'
            room_heights                = 'tall-ish'
            steepness                   = 'more'
            beams                       = 'some'
            float_overall_lighting_mult = '0.50'
            float_minimum_brightness    = '24'
            float_maximum_brightness    = '88'
        }
        'Promethium Foundry' = @{
            theme                       = 'tech'
            float_size                  = '38'
            hallways                    = 'some'
            doors                       = 'some'
            liquids                     = 'more'
            cages                       = 'more'
            windows                     = 'more'
            big_rooms                   = 'more'
            sub_rooms                   = 'some'
            room_size_consistency       = 'mixed'
            room_size_multiplier        = '1.15'
            room_area_multiplier        = '2.3'
            room_heights                = 'tall'
            steepness                   = 'heaps'
            beams                       = 'heaps'
            float_overall_lighting_mult = '0.54'
            float_minimum_brightness    = '32'
            float_maximum_brightness    = '112'
        }
        'Breached Void Deck' = @{
            theme                       = 'tech'
            float_size                  = '40'
            hallways                    = 'some'
            doors                       = 'more'
            outdoors                    = 'more'
            scenics                     = 'more'
            windows                     = 'more'
            caves                       = 'some'
            big_rooms                   = 'more'
            sub_rooms                   = 'few'
            room_size_consistency       = 'mixed'
            room_size_multiplier        = '1.25'
            room_area_multiplier        = '2.5'
            room_heights                = 'tall'
            steepness                   = 'some'
            beams                       = 'some'
            float_overall_lighting_mult = '0.60'
            float_minimum_brightness    = '36'
            float_maximum_brightness    = '120'
        }
        'Warp-Tainted Basilica' = @{
            theme                       = 'mostly_hell'
            float_size                  = '38'
            hallways                    = 'more'
            doors                       = 'some'
            symmetry                    = 'heaps'
            teleporters                 = 'some'
            traps                       = 'some'
            windows                     = 'some'
            big_rooms                   = 'more'
            sub_rooms                   = 'more'
            room_size_consistency       = 'bounded'
            room_size_multiplier        = '1.1'
            room_area_multiplier        = '2.2'
            room_heights                = 'tall'
            steepness                   = 'some'
            beams                       = 'heaps'
            float_overall_lighting_mult = '0.50'
            float_minimum_brightness    = '26'
            float_maximum_brightness    = '96'
        }
        'Ork Scrap-Hulk' = @{
            theme                       = 'mixed'
            float_size                  = '38'
            hallways                    = 'some'
            doors                       = 'some'
            caves                       = 'more'
            cages                       = 'some'
            big_rooms                   = 'more'
            sub_rooms                   = 'more'
            room_size_consistency       = 'mixed'
            room_size_multiplier        = '1.15'
            room_area_multiplier        = '2.4'
            room_heights                = 'tall-ish'
            steepness                   = 'more'
            beams                       = 'more'
            float_overall_lighting_mult = '0.56'
            float_minimum_brightness    = '34'
            float_maximum_brightness    = '114'
        }
        'Hive Spire Fortress' = @{
            theme                       = 'mostly_urban'
            float_size                  = '44'
            hallways                    = 'some'
            doors                       = 'some'
            outdoors                    = 'some'
            windows                     = 'heaps'
            cages                       = 'more'
            big_rooms                   = 'heaps'
            sub_rooms                   = 'some'
            room_size_consistency       = 'mixed'
            room_size_multiplier        = '1.35'
            room_area_multiplier        = '2.7'
            room_heights                = 'tall'
            steepness                   = 'more'
            beams                       = 'more'
            float_overall_lighting_mult = '0.58'
            float_minimum_brightness    = '36'
            float_maximum_brightness    = '122'
        }
        'Ruined Hive City' = @{
            theme                       = 'urban'
            float_size                  = '42'
            hallways                    = 'few'
            doors                       = 'few'
            outdoors                    = 'heaps'
            scenics                     = 'more'
            windows                     = 'heaps'
            big_rooms                   = 'heaps'
            sub_rooms                   = 'some'
            room_size_consistency       = 'mixed'
            room_size_multiplier        = '1.35'
            room_area_multiplier        = '2.8'
            room_heights                = 'tall'
            steepness                   = 'more'
            beams                       = 'some'
            float_overall_lighting_mult = '0.82'
            float_minimum_brightness    = '56'
            float_maximum_brightness    = '168'
        }
    }
}

function New-GzdTailoredObsidianConfig {
    param(
        [string]$GameDir,
        [hashtable]$Overrides = @{},
        [string]$Architecture = '',
        [string]$OutputPath = ''
    )
    $baseConfig = Get-GzdObsidianConfigPath
    if (-not (Test-Path -LiteralPath $baseConfig)) {
        throw "Obsidian config is missing: $baseConfig"
    }
    if (-not $OutputPath) {
        $genDir = Get-GzdGeneratedDir $GameDir
        if (-not (Test-Path -LiteralPath $genDir)) {
            New-Item -ItemType Directory -Force -Path $genDir | Out-Null
        }
        $OutputPath = Join-Path $genDir 'obsidian-active.txt'
    }
    $lines = Get-Content -LiteralPath $baseConfig
    $remaining = @{}
    if ($Architecture) {
        $presets = Get-GzdArchitecturePresets
        if ($presets.Contains($Architecture)) {
            foreach ($pk in $presets[$Architecture].Keys) {
                $remaining[$pk] = [string]$presets[$Architecture][$pk]
            }
        }
    }
    foreach ($k in $Overrides.Keys) {
        $remaining[$k] = [string]$Overrides[$k]
    }
    $outLines = New-Object System.Collections.Generic.List[string]
    foreach ($line in $lines) {
        $matched = $false
        if ($line -match '^\s*([A-Za-z0-9_]+)\s*=') {
            $key = $Matches[1]
            if ($remaining.ContainsKey($key)) {
                $outLines.Add(('{0} = {1}' -f $key, $remaining[$key]))
                $remaining.Remove($key)
                $matched = $true
            }
        }
        if (-not $matched) {
            if ($line -match '^\s*@misc\s*=' -and $remaining.Count -gt 0) {
                foreach ($k in ($remaining.Keys | Sort-Object)) {
                    $outLines.Add(('{0} = {1}' -f $k, $remaining[$k]))
                }
                $remaining.Clear()
            }
            $outLines.Add($line)
        }
    }
    if ($remaining.Count -gt 0) {
        foreach ($k in ($remaining.Keys | Sort-Object)) {
            $outLines.Add(('{0} = {1}' -f $k, $remaining[$k]))
        }
    }
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllLines($OutputPath, $outLines, $utf8NoBom)
    return $OutputPath
}

function Invoke-GzdGenerateHulk {
    param(
        [string]$GameDir,
        [string]$Seed = '',
        [string]$ConfigPath = ''
    )
    $exe = Get-GzdObsidianExe $GameDir
    if (-not $exe) {
        $exe = Install-GzdObsidian -GameDir $GameDir
    }
    $config = if ($ConfigPath) { $ConfigPath } else { Get-GzdObsidianConfigPath }
    if (-not (Test-Path -LiteralPath $config)) {
        throw "Obsidian config is missing: $config"
    }
    $wad = Get-GzdGeneratedWadPath $GameDir
    $pk3 = Get-GzdGeneratedPk3Path $GameDir
    $wadDir = Split-Path -Parent $wad
    if (-not (Test-Path -LiteralPath $wadDir)) {
        New-Item -ItemType Directory -Force -Path $wadDir | Out-Null
    }
    if (Test-Path -LiteralPath $wad) {
        Remove-Item -LiteralPath $wad -Force
    }
    if (Test-Path -LiteralPath $pk3) {
        Remove-Item -LiteralPath $pk3 -Force
    }
    # Obsidian v20 --batch still keys off the requested path, but a ZDoom/Doom II
    # build writes spacehulk_run.pk3 (a zip that contains spacehulk_run.wad)
    # even when the batch target ends in .wad.
    $obsidianArgs = @('--batch', $wad, '--load', $config)
    if ($Seed -ne '') {
        $obsidianArgs += ('seed={0}' -f $Seed)
    }
    Write-GzdLog "Generating Space Hulk map with Obsidian v20"
    $work = Split-Path -Parent $exe
    $proc = Start-Process -FilePath $exe -WorkingDirectory $work -ArgumentList $obsidianArgs -Wait -PassThru -NoNewWindow
    if ($proc.ExitCode -ne 0) {
        throw "Obsidian batch generation failed with exit code $($proc.ExitCode)."
    }
    $written = Get-GzdGeneratedMapPath $GameDir
    if (-not $written) {
        throw "Obsidian did not write $wad or $pk3"
    }
    return $written
}

function Get-GzdSpaceHulkExe {
    param([string]$GameDir)
    $uz = Join-Path (Join-Path $GameDir 'uzdoom') 'uzdoom.exe'
    if (Test-Path -LiteralPath $uz) { return $uz }
    return (Get-GzdEngineExe $GameDir)
}

# Stable 31-bit hash of a seed string (independent of .NET hash randomization).
function Get-GzdSeedInt {
    param([string]$Seed)
    if ($null -eq $Seed) { $Seed = '' }
    $s = $Seed.Trim()
    if ($s -eq '') { return 1 }
    $n = [long]0
    if ([long]::TryParse($s, [ref]$n)) {
        $n = [Math]::Abs($n % 2147483647)
        if ($n -eq 0) { $n = 1 }
        return [int]$n
    }
    [uint32]$h = 2166136261
    foreach ($b in [System.Text.Encoding]::UTF8.GetBytes($s)) {
        $h = [uint32](((([uint64]$h -bxor [uint64]$b) * 16777619)) % 4294967296)
    }
    $v = [int]($h % 2147483647)
    if ($v -eq 0) { $v = 1 }
    return $v
}

function New-GzdRandomSeed {
    return [string](Get-Random -Minimum 1 -Maximum 2147483647)
}

# Deterministically resolve 'Random Biome' from the run seed.
function Resolve-GzdBiomeName {
    param([string]$ArchName, [string]$Seed)
    if ($ArchName -ne 'Random Biome') { return $ArchName }
    $names = @((Get-GzdArchitecturePresets).Keys)
    if ($names.Count -lt 1) { return 'Space Hulk Corridors' }
    $rng = [System.Random]::new([int]((Get-GzdSeedInt $Seed) -bxor 0x5BD1E995))
    return [string]$names[$rng.Next(0, $names.Count)]
}

$script:GzdStyleLadder = @('none', 'rare', 'few', 'less', 'some', 'more', 'heaps')

function Get-GzdStyleIndex {
    param([string]$Value)
    if ($null -eq $Value) { return -1 }
    $v = $Value.Trim().ToLowerInvariant()
    if ($v -eq 'lots') { $v = 'more' }
    return [array]::IndexOf($script:GzdStyleLadder, $v)
}

function Step-GzdStyle {
    param([string]$Value, [int]$Delta)
    $idx = Get-GzdStyleIndex $Value
    if ($idx -lt 0) { return $Value }
    $idx = [Math]::Max(0, [Math]::Min($script:GzdStyleLadder.Count - 1, $idx + $Delta))
    return $script:GzdStyleLadder[$idx]
}

# Deterministic per-seed structural jitter + auto-scale for big battles.
# Same seed + same settings always yields the same overrides.
function Get-GzdScaledObsidianOverrides {
    param(
        [hashtable]$Overrides = @{},
        [string]$Seed = '',
        [int]$MissionMode = 0,
        [int]$ForceType = 0,
        [int]$GuardAllies = 0,
        [int]$EnemyFaction = 0,
        [ValidateSet('Auto', 'Compact', 'Standard', 'Large', 'Massive')]
        [string]$MapSizeOverride = 'Auto',
        [ValidateSet('Default', 'Pitch Black', 'Grimdark', 'Standard', 'Bright')]
        [string]$LightingMood = 'Default'
    )
    $out = @{}
    foreach ($k in $Overrides.Keys) { $out[$k] = [string]$Overrides[$k] }

    # Legacy 'lots' is not an Obsidian v20 style value (it silently behaves as
    # 'some'); normalize it to 'more' so the intended "lots" actually applies.
    foreach ($k in @($out.Keys)) {
        if ([string]$out[$k] -eq 'lots') { $out[$k] = 'more' }
    }
    # ui_pickups.weapons does not accept 'few' in Obsidian v20.
    if ($out.ContainsKey('weapons') -and [string]$out['weapons'] -eq 'few') {
        $out['weapons'] = 'normal'
    }
    # Clamp Obsidian v20's float_overall_lighting_mult slider to its valid [0.50, 1.50] range.
    if ($out.ContainsKey('float_overall_lighting_mult')) {
        $lm = 0.0
        if ([double]::TryParse([string]$out['float_overall_lighting_mult'], [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$lm)) {
            $lm = [Math]::Max(0.50, [Math]::Min(1.50, $lm))
            $out['float_overall_lighting_mult'] = $lm.ToString('0.00', [System.Globalization.CultureInfo]::InvariantCulture)
        }
    }

    $rng = [System.Random]::new((Get-GzdSeedInt $Seed))

    # float_size jitter -2..+3
    $baseSize = 26.0
    if ($out.ContainsKey('float_size')) { [void][double]::TryParse([string]$out['float_size'], [ref]$baseSize) }
    $jit = $rng.Next(-2, 4)
    $size = [int][Math]::Round($baseSize) + $jit

    # Optionally vary one or two structural knobs by one step.
    $knobs = @('room_size_consistency', 'windows', 'cages', 'liquids', 'symmetry', 'steepness')
    $varyCount = $rng.Next(0, 3)
    $pool = New-Object System.Collections.Generic.List[string]
    foreach ($k in $knobs) { $pool.Add($k) }
    for ($i = 0; $i -lt $varyCount -and $pool.Count -gt 0; $i++) {
        $pick = $rng.Next(0, $pool.Count)
        $key = $pool[$pick]
        $pool.RemoveAt($pick)
        $dir = if ($rng.Next(0, 2) -eq 0) { -1 } else { 1 }
        if ($key -eq 'room_size_consistency') {
            $cur = if ($out.ContainsKey($key)) { [string]$out[$key] } else { 'bounded' }
            if ($cur -eq 'mixed') { continue }
            $ladder = @('normal', 'bounded', 'strict')
            $ci = [array]::IndexOf($ladder, $cur)
            if ($ci -lt 0) { continue }
            $ci = [Math]::Max(0, [Math]::Min(2, $ci + $dir))
            $out[$key] = $ladder[$ci]
        }
        else {
            $cur = if ($out.ContainsKey($key)) { [string]$out[$key] } else { 'none' }
            if ($cur -eq 'mixed') { continue }
            $nv = Step-GzdStyle -Value $cur -Delta $dir
            if ($nv -ne $cur) { $out[$key] = $nv }
        }
    }

    $bigMode = ($MissionMode -eq 5 -or $MissionMode -eq 6)
    $combined = ($ForceType -eq 2)
    $guard = ($GuardAllies -eq 1)
    $bigFaction = ($EnemyFaction -eq 3 -or $EnemyFaction -eq 4 -or $EnemyFaction -eq 5)
    if ($bigMode -or $combined -or $guard -or $bigFaction) {
        if ($bigMode) { $size += 4 }
        if ($guard) { $size += 3 }
        if ($combined) { $size += 3 }
        if ($bigFaction) { $size += 2 }
        $size = [Math]::Max(32, [Math]::Min(48, $size))

        $minMult = if ($bigMode -and $guard) { 1.15 } else { 0.95 }
        $curMult = 0.5
        if ($out.ContainsKey('room_size_multiplier')) {
            $parsed = 0.0
            if ([double]::TryParse([string]$out['room_size_multiplier'], [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$parsed)) { $curMult = $parsed }
            else { $curMult = 1.0 }
        }
        if ($curMult -lt $minMult) {
            $out['room_size_multiplier'] = $minMult.ToString('0.00', [System.Globalization.CultureInfo]::InvariantCulture)
        }

        # 'lots' in the design maps to Obsidian's 'more' (between 'some' and 'heaps').
        $minBig = if ($bigMode) { 'more' } else { 'some' }
        $curBig = if ($out.ContainsKey('big_rooms')) { [string]$out['big_rooms'] } else { 'some' }
        if ($curBig -ne 'mixed') {
            $ci = Get-GzdStyleIndex $curBig
            $mi = Get-GzdStyleIndex $minBig
            if ($ci -lt $mi) { $out['big_rooms'] = $minBig }
        }
    }
    else {
        $size = [Math]::Max(10, [Math]::Min(75, $size))
    }
    switch ($MapSizeOverride) {
        'Compact'  { $size = [Math]::Max(20, 24 + $rng.Next(-2, 3)) }
        'Standard' { $size = 32 + $rng.Next(-2, 3) }
        'Large'    { $size = 40 + $rng.Next(-2, 3) }
        'Massive'  { $size = [Math]::Min(52, 48 + $rng.Next(-2, 3)) }
    }
    $out['float_size'] = [string]$size

    switch ($LightingMood) {
        'Pitch Black' {
            $out['float_overall_lighting_mult'] = '0.50'
            $out['float_minimum_brightness']    = '0'
            $out['float_maximum_brightness']    = '96'
        }
        'Grimdark' {
            $out['float_overall_lighting_mult'] = '0.72'
            $out['float_minimum_brightness']    = '16'
            $out['float_maximum_brightness']    = '144'
        }
        'Standard' {
            $out['float_overall_lighting_mult'] = '1.00'
            $out['float_minimum_brightness']    = '48'
            $out['float_maximum_brightness']    = '192'
        }
        'Bright' {
            $out['float_overall_lighting_mult'] = '1.25'
            $out['float_minimum_brightness']    = '96'
            $out['float_maximum_brightness']    = '240'
        }
    }
    return $out
}

# ---------------------------------------------------------------------------
# Space Hulk: logs, Armory & Visuals preferences, drop-in pack importer.
# ---------------------------------------------------------------------------
$script:SHUtf8NoBom = New-Object System.Text.UTF8Encoding($false)
$script:SHCrc32Table = $null

function Get-SHLogsDir {
    param([string]$GameDir)
    if (-not $GameDir) { $GameDir = Get-GzdDefaultGameDir }
    $dir = Join-Path $GameDir 'logs'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    return $dir
}

function Write-LauncherLog {
    param([string]$Message, [string]$GameDir, [string]$Level = 'INFO')
    try {
        $path = Join-Path (Get-SHLogsDir $GameDir) 'launcher.log'
        if ((Test-Path -LiteralPath $path) -and ((Get-Item -LiteralPath $path).Length -gt 512KB)) {
            $old = Join-Path (Split-Path -Parent $path) 'launcher.old.log'
            if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Force }
            Move-Item -LiteralPath $path -Destination $old -Force
        }
        $line = '[{0}] [{1}] {2}{3}' -f (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'), $Level, $Message, [Environment]::NewLine
        [System.IO.File]::AppendAllText($path, $line, $script:SHUtf8NoBom)
    }
    catch { }
}

function New-SHEngineLogPath {
    param([string]$GameDir)
    $dir = Get-SHLogsDir $GameDir
    foreach ($pat in @('uzdoom-*.log', 'uzdoom-*.err.log')) {
        $keep = @(Get-ChildItem -LiteralPath $dir -Filter $pat -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTimeUtc -Descending | Select-Object -Skip 9)
        foreach ($f in $keep) { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction SilentlyContinue }
    }
    return (Join-Path $dir ('uzdoom-{0}.log' -f (Get-Date).ToString('yyyyMMdd-HHmmss')))
}

function Test-SHEngineLogProblem {
    param(
        [string]$LogPath,
        [string]$ErrLogPath = ''
    )
    $pattern = '(?im)^.*(Script error|Fatal Error|Execution could not continue|Address could not be mapped|Access violation|Segmentation fault|Unhandled exception|I_FatalError|VM execution aborted|Could not open|W_OpenLump|LoadActors:.*error).*$'
    foreach ($p in @($LogPath, $ErrLogPath)) {
        if (-not $p -or -not (Test-Path -LiteralPath $p)) { continue }
        try {
            $raw = [System.IO.File]::ReadAllText($p)
            if (-not $raw) { continue }
            $m = [regex]::Match($raw, $pattern)
            if ($m.Success) { return $m.Value.Trim() }
        }
        catch { }
    }
    return $null
}

function Get-SHPackDir {
    param([string]$GameDir, [ValidateSet('sprite', 'texture')][string]$Kind)
    if (-not $GameDir) { $GameDir = Get-GzdDefaultGameDir }
    $dir = Join-Path $GameDir $(if ($Kind -eq 'sprite') { 'sprite_packs' } else { 'texture_packs' })
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    return $dir
}

function Get-SHPackList {
    param([string]$GameDir, [ValidateSet('sprite', 'texture')][string]$Kind)
    $classic = if ($Kind -eq 'sprite') { 'Classic TC Sprites' } else { 'Classic Deathwing Textures' }
    $list = New-Object System.Collections.Generic.List[string]
    $list.Add($classic)
    $dir = Get-SHPackDir -GameDir $GameDir -Kind $Kind
    foreach ($f in @(Get-ChildItem -LiteralPath $dir -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -match '^\.(pk3|wad|pk7|zip)$' -and $_.Name -notlike '_*' } | Sort-Object Name)) {
        $list.Add($f.Name)
    }
    return @($list)
}

function Resolve-SHPackPath {
    param([string]$GameDir, [ValidateSet('sprite', 'texture')][string]$Kind, [string]$Name)
    if (-not $Name -or $Name -like 'Classic *') { return $null }
    $p = Join-Path (Get-SHPackDir -GameDir $GameDir -Kind $Kind) $Name
    if (Test-Path -LiteralPath $p) { return $p }
    return $null
}

function Get-SHVisualsPath {
    param([string]$GameDir)
    if (-not $GameDir) { $GameDir = Get-GzdDefaultGameDir }
    $dir = Join-Path $GameDir 'state'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    return (Join-Path $dir 'visuals.json')
}

function Get-SHPlayerClasses {
    # Single source of truth matching mods/spacehulk_squad_ai/mapinfo.txt + zscript/classes.zs Player.DisplayName.
    return @(
        'Tactical Terminator',
        'Heavy Terminator',
        'Apothecary Terminator',
        'Librarian Terminator',
        'Standard Astartes',
        'Chaplain Terminator',
        'Assault Terminator',
        'Assault Vanguard'
    )
}

function Resolve-SHPlayerClass {
    param([string]$Name, [string]$Default = 'Tactical Terminator')
    $valid = @(Get-SHPlayerClasses)
    if ($Name) {
        $trimmed = $Name.Trim()
        foreach ($c in $valid) {
            if ($c -ieq $trimmed) { return $c }
        }
    }
    if ($Default -and ($valid -contains $Default)) { return $Default }
    return $valid[0]
}

function Get-SHVisualsDefaults {
    return [ordered]@{
        spritePack       = 'Classic TC Sprites'
        texturePack      = 'Classic Deathwing Textures'
        useCustomChapter = $false
        chapter          = ''
        customArmorHex   = '#2E6B3E'
        customTrimHex    = '#D4AF37'
        helmetCam        = $true
        voxFeed          = $true
        auspexAudio      = $true
        hulkAmbience     = $true
        keybindHint      = $true
        playerClass      = 'Tactical Terminator'
        loadout          = 0
        meleeLoadout     = 0
        classLoadouts    = [ordered]@{}
    }
}

function Read-SHVisuals {
    param([string]$GameDir)
    $v = Get-SHVisualsDefaults
    $path = Get-SHVisualsPath $GameDir
    if (Test-Path -LiteralPath $path) {
        try {
            $j = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
            foreach ($k in @($v.Keys)) {
                if ($null -ne $j -and ($j.PSObject.Properties.Name -contains $k) -and $null -ne $j.$k) {
                    if ($v[$k] -is [bool]) { $v[$k] = [bool]$j.$k }
                    elseif ($v[$k] -is [int]) { $v[$k] = [Math]::Max(0, [Math]::Min(5, [int]$j.$k)) }
                    elseif ($k -eq 'classLoadouts') {
                        $cl = [ordered]@{}
                        foreach ($prop in $j.classLoadouts.PSObject.Properties) {
                            $clsKey = Resolve-SHPlayerClass -Name $prop.Name -Default ''
                            if ($clsKey -and $null -ne $prop.Value) {
                                $loVal = if ($null -ne $prop.Value.PSObject.Properties['loadout'] -and $null -ne $prop.Value.loadout) { [Math]::Max(0, [Math]::Min(5, [int]$prop.Value.loadout)) } else { 0 }
                                $mlVal = if ($null -ne $prop.Value.PSObject.Properties['meleeLoadout'] -and $null -ne $prop.Value.meleeLoadout) { [Math]::Max(0, [Math]::Min(5, [int]$prop.Value.meleeLoadout)) } else { 0 }
                                $cl[$clsKey] = [ordered]@{ loadout = $loVal; meleeLoadout = $mlVal }
                            }
                        }
                        $v[$k] = $cl
                    }
                    else { $v[$k] = [string]$j.$k }
                }
            }
        }
        catch { Write-LauncherLog -GameDir $GameDir -Level 'WARN' -Message ('Could not read visuals.json: ' + $_.Exception.Message) }
    }
    $v.playerClass = Resolve-SHPlayerClass -Name ([string]$v.playerClass)
    foreach ($hk in @('customArmorHex', 'customTrimHex')) {
        if ($v[$hk] -notmatch '^#[0-9A-Fa-f]{6}$') { $v[$hk] = (Get-SHVisualsDefaults)[$hk] }
    }
    $resolved = Resolve-SHChapterKey -GameDir $GameDir -Visuals $v
    if ([string]$v.chapter -ne $resolved) {
        $v.chapter = $resolved
        try { Save-SHVisuals -GameDir $GameDir -Visuals $v | Out-Null } catch { }
    }
    else { $v.chapter = $resolved }
    return $v
}


function Get-SHChapterCatalog {
    return @(
        @{ Key = 'ultramarines';   Label = 'Ultramarines'; Engine = 2; Custom = $false; Classic = $false; Armor = '#1E4C9A'; Trim = '#D4AF37' }
        @{ Key = 'blood_angels';   Label = 'Blood Angels'; Engine = 1; Custom = $false; Classic = $false; Armor = '#8C1C1C'; Trim = '#D4AF37' }
        @{ Key = 'dark_angels';    Label = 'Dark Angels'; Engine = 0; Custom = $false; Classic = $false; Armor = '#1F4A32'; Trim = '#D8D0B0' }
        @{ Key = 'space_wolves';   Label = 'Space Wolves'; Engine = 3; Custom = $false; Classic = $false; Armor = '#6E8499'; Trim = '#D6C15A' }
        @{ Key = 'imperial_fists'; Label = 'Imperial Fists'; Engine = 2; Custom = $true; Classic = $false; Armor = '#E0B000'; Trim = '#1F1F1F' }
        @{ Key = 'salamanders';    Label = 'Salamanders'; Engine = 0; Custom = $true; Classic = $false; Armor = '#2E6B3E'; Trim = '#D4AF37' }
        @{ Key = 'black_templars'; Label = 'Black Templars'; Engine = 4; Custom = $false; Classic = $false; Armor = '#1A1A1A'; Trim = '#E6E6E6' }
        @{ Key = 'raven_guard';    Label = 'Raven Guard'; Engine = 4; Custom = $true; Classic = $false; Armor = '#1C1F24'; Trim = '#D8D8D8' }
        @{ Key = 'deathwing';      Label = 'Deathwing / Classic'; Engine = 0; Custom = $false; Classic = $true; Armor = '#C8C0A8'; Trim = '#D4AF37' }
        @{ Key = 'custom';         Label = 'Custom Chapter (RGB)'; Engine = 2; Custom = $true; Classic = $false; Armor = ''; Trim = '' }
    )
}

function Resolve-SHChapterKey {
    param([string]$GameDir, [System.Collections.IDictionary]$Visuals)
    $chRaw = if ($Visuals -is [System.Collections.IDictionary] -and $Visuals.Contains('chapter')) { $Visuals['chapter'] } elseif ($null -ne $Visuals.PSObject.Properties['chapter']) { $Visuals.chapter } else { '' }
    $key = ([string]$chRaw).Trim().ToLowerInvariant()
    $known = @(Get-SHChapterCatalog | ForEach-Object { $_.Key })
    if ($known -contains $key) { return $key }
    if ([bool]$Visuals.useCustomChapter) { return 'custom' }
    $camp = Join-Path (Join-Path $GameDir 'state') 'campaign.json'
    $idx = 2
    if (Test-Path -LiteralPath $camp) {
        try {
            $cj = Get-Content -LiteralPath $camp -Raw | ConvertFrom-Json
            if ($null -ne $cj -and $null -ne $cj.chapter) { $idx = [int]$cj.chapter }
        } catch { }
    }
    switch ($idx) {
        0 { return 'dark_angels' }
        1 { return 'blood_angels' }
        3 { return 'space_wolves' }
        4 { return 'black_templars' }
        default { return 'ultramarines' }
    }
}

function Get-SHChapterChoice {
    param([string]$Key)
    foreach ($c in @(Get-SHChapterCatalog)) {
        if ($c.Key -eq $Key) { return $c }
    }
    return (Get-SHChapterCatalog | Where-Object { $_.Key -eq 'ultramarines' } | Select-Object -First 1)
}

function Write-SHChapterTranslationPack {
    param([string]$GameDir, [string]$ArmorHex)
    $dir = Join-Path $GameDir 'state'
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    $dest = Join-Path $dir 'sh_chapter_colors.pk3'
    $h = ([string]$ArmorHex).TrimStart('#')
    if ($h -notmatch '^[0-9A-Fa-f]{6}$') { $h = '808080' }
    $r = [Convert]::ToInt32($h.Substring(0, 2), 16) / 255.0
    $g = [Convert]::ToInt32($h.Substring(2, 2), 16) / 255.0
    $b = [Convert]::ToInt32($h.Substring(4, 2), 16) / 255.0
    $dark = ('{0:0.###},{1:0.###},{2:0.###}' -f ($r * 0.16), ($g * 0.16), ($b * 0.16))
    $light = ('{0:0.###},{1:0.###},{2:0.###}' -f ([Math]::Min(1.6, $r * 1.15)), ([Math]::Min(1.6, $g * 1.15)), ([Math]::Min(1.6, $b * 1.15)))
    # Recolor ONLY the neutral greyscale armor ramp (Doom palette 80:111) so visors, lenses,
    # weapons, gold trim, pure black recesses, and Apothecary whites stay crisp and un-washed.
    $r1 = [int][Math]::Max(0, [Math]::Min(255, [Math]::Round($r * 42.0)))
    $g1 = [int][Math]::Max(0, [Math]::Min(255, [Math]::Round($g * 42.0)))
    $b1 = [int][Math]::Max(0, [Math]::Min(255, [Math]::Round($b * 42.0)))
    $r2 = [int][Math]::Max(0, [Math]::Min(255, [Math]::Round($r * 255.0)))
    $g2 = [int][Math]::Max(0, [Math]::Min(255, [Math]::Round($g * 255.0)))
    $b2 = [int][Math]::Max(0, [Math]::Min(255, [Math]::Round($b * 255.0)))
    $body = 'SH_CH_CUSTOM = "80:111=[' + $r2 + ',' + $g2 + ',' + $b2 + ']:[' + $r1 + ',' + $g1 + ',' + $b1 + ']"' + [Environment]::NewLine
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Force }
    $zip = [System.IO.Compression.ZipFile]::Open($dest, 'Create')
    try {
        $entry = $zip.CreateEntry('TRNSLATE')
        $writer = New-Object System.IO.StreamWriter($entry.Open(), (New-Object System.Text.UTF8Encoding $false))
        $writer.Write($body)
        $writer.Dispose()
    }
    finally { $zip.Dispose() }
    return $dest
}

function Save-SHVisuals {
    param([string]$GameDir, [System.Collections.IDictionary]$Visuals)
    $path = Get-SHVisualsPath $GameDir
    [System.IO.File]::WriteAllText($path, ($Visuals | ConvertTo-Json -Depth 4), $script:SHUtf8NoBom)
    return $path
}

function ConvertTo-SHRgbString {
    param([string]$Hex)
    $h = ([string]$Hex).TrimStart('#')
    if ($h -notmatch '^[0-9A-Fa-f]{6}$') { $h = '2E6B3E' }
    return ('{0},{1},{2}' -f [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16))
}

function Get-SHVisualLaunchArgs {
    # Returns launch arguments for the saved Armory & Visuals preferences.
    param([string]$GameDir, [System.Collections.IDictionary]$Visuals)
    if ($null -eq $Visuals) { $Visuals = Read-SHVisuals $GameDir }
    $files = New-Object System.Collections.Generic.List[string]
    foreach ($pair in @(@('sprite', $Visuals.spritePack), @('texture', $Visuals.texturePack))) {
        $p = Resolve-SHPackPath -GameDir $GameDir -Kind $pair[0] -Name ([string]$pair[1])
        if ($p) { $files.Add($p) }
    }
    $choice = Get-SHChapterChoice ([string]$Visuals.chapter)
    $armorHex = [string]$Visuals.customArmorHex
    $trimHex = [string]$Visuals.customTrimHex
    if ($choice.Custom -and $choice.Key -ne 'custom' -and $choice.Armor) {
        $armorHex = [string]$choice.Armor
        $trimHex = [string]$choice.Trim
    }
    if ($choice.Custom) {
        $files.Add((Write-SHChapterTranslationPack -GameDir $GameDir -ArmorHex $armorHex))
    }
    if (Get-Command Write-SHAssetOverridePack -ErrorAction SilentlyContinue) {
        $ovPack = Write-SHAssetOverridePack -GameDir $GameDir -Visuals $Visuals
        if ($ovPack) { $files.Add($ovPack) }
    }
    $sets = New-Object System.Collections.Generic.List[string]

    $map = [ordered]@{
        sh_chapter          = [string]$choice.Engine
        sh_custom_chapter   = $(if ($choice.Custom) { '1' } else { '0' })
        sh_chapter_classic  = $(if ($choice.Classic) { '1' } else { '0' })
        sh_chapter_label    = ([string]$choice.Label).ToUpperInvariant()
        sh_custom_armor_rgb = (ConvertTo-SHRgbString $armorHex)
        sh_custom_trim_rgb  = (ConvertTo-SHRgbString $trimHex)
        sh_helmet_cam       = $(if ($Visuals.helmetCam) { '1' } else { '0' })
        sh_vox_feed         = $(if ($Visuals.voxFeed) { '1' } else { '0' })
        sh_auspex_audio     = $(if ($Visuals.auspexAudio) { '1' } else { '0' })
        sh_hulk_ambience    = $(if ($Visuals.hulkAmbience) { '1' } else { '0' })
        sh_keybind_hint     = $(if ($Visuals.keybindHint) { '1' } else { '0' })
    }
    foreach ($k in $map.Keys) { $sets.Add('+set'); $sets.Add($k); $sets.Add([string]$map[$k]) }
    # Load optional Weapon Lab tuning (damage, fire rate, magazine size) saved from Armory
    $wtPath = Join-Path (Join-Path $GameDir 'state') 'weapon_tuning.json'
    if (Test-Path -LiteralPath $wtPath) {
        try {
            $wt = Get-Content -LiteralPath $wtPath -Raw | ConvertFrom-Json
            foreach ($prop in $wt.PSObject.Properties) {
                $wk = [string]$prop.Name
                $wv = $prop.Value
                if ($null -ne $wv.PSObject.Properties['damage'] -and [int]$wv.damage -gt 0) {
                    $sets.Add('+set'); $sets.Add("sh_wpn_dmg_$wk"); $sets.Add([string][int]$wv.damage)
                }
                if ($null -ne $wv.PSObject.Properties['fireRate'] -and [double]$wv.fireRate -gt 0) {
                    $sets.Add('+set'); $sets.Add("sh_wpn_rof_$wk"); $sets.Add(([double]$wv.fireRate).ToString('0.00', [System.Globalization.CultureInfo]::InvariantCulture))
                }
                if ($null -ne $wv.PSObject.Properties['magSize'] -and [int]$wv.magSize -gt 0) {
                    $sets.Add('+set'); $sets.Add("sh_wpn_mag_$wk"); $sets.Add([string][int]$wv.magSize)
                }
            }
        }
        catch { Write-LauncherLog -GameDir $GameDir -Level 'WARN' -Message ('Failed applying weapon_tuning.json CVars: ' + $_.Exception.Message) }
    }
    return @{ Files = @($files); Sets = @($sets) }
}

function Get-SHCrc32 {
    param([byte[]]$Bytes)
    if ($null -eq $script:SHCrc32Table) {
        $t = New-Object 'uint32[]' 256
        for ($n = 0; $n -lt 256; $n++) {
            [uint32]$c = $n
            for ($k = 0; $k -lt 8; $k++) {
                if ($c -band 1) { $c = [uint32](0xEDB88320 -bxor ($c -shr 1)) } else { $c = [uint32]($c -shr 1) }
            }
            $t[$n] = $c
        }
        $script:SHCrc32Table = $t
    }
    [uint32]$crc = [uint32]::MaxValue
    foreach ($b in $Bytes) {
        $crc = [uint32]($script:SHCrc32Table[[int](($crc -bxor $b) -band 0xFF)] -bxor ($crc -shr 8))
    }
    return [uint32]($crc -bxor [uint32]::MaxValue)
}

function ConvertTo-SHBigEndian {
    param([uint32]$Value)
    return , [byte[]]@([byte](($Value -shr 24) -band 0xFF), [byte](($Value -shr 16) -band 0xFF), [byte](($Value -shr 8) -band 0xFF), [byte]($Value -band 0xFF))
}

function Read-SHBigEndian {
    param([byte[]]$Bytes, [int]$Offset)
    return [uint32](([uint32]$Bytes[$Offset] -shl 24) -bor ([uint32]$Bytes[$Offset + 1] -shl 16) -bor ([uint32]$Bytes[$Offset + 2] -shl 8) -bor [uint32]$Bytes[$Offset + 3])
}

function Repair-SHSpritePng {
    # Injects a bottom-center grAb offset chunk before IDAT when missing.
    param([byte[]]$Bytes)
    $sig = [byte[]]@(137, 80, 78, 71, 13, 10, 26, 10)
    if ($Bytes.Length -lt 8) { return @{ Bytes = $Bytes; Fixed = $false } }
    for ($i = 0; $i -lt 8; $i++) { if ($Bytes[$i] -ne $sig[$i]) { return @{ Bytes = $Bytes; Fixed = $false } } }
    $pos = 8
    $idat = -1
    while ($pos + 8 -le $Bytes.Length) {
        $len = [int](Read-SHBigEndian $Bytes $pos)
        $type = [System.Text.Encoding]::ASCII.GetString($Bytes, $pos + 4, 4)
        if ($type -eq 'grAb') { return @{ Bytes = $Bytes; Fixed = $false } }
        if ($type -eq 'IDAT') { $idat = $pos; break }
        $pos += 12 + $len
    }
    if ($idat -lt 0) { return @{ Bytes = $Bytes; Fixed = $false } }

    Add-Type -AssemblyName System.Drawing
    $ms = New-Object System.IO.MemoryStream(,$Bytes)
    $img = [System.Drawing.Bitmap]::FromStream($ms)
    try {
        $w = $img.Width; $h = $img.Height
        $bottom = -1
        for ($y = $h - 1; $y -ge 0 -and $bottom -lt 0; $y--) {
            for ($x = 0; $x -lt $w; $x++) {
                if ($img.GetPixel($x, $y).A -gt 0) { $bottom = $y; break }
            }
        }
        if ($bottom -lt 0) { $bottom = $h - 1 }
        $ox = [int][Math]::Floor($w / 2)
        $oy = $bottom + 1
    }
    finally { $img.Dispose(); $ms.Dispose() }

    $typeData = New-Object System.Collections.Generic.List[byte]
    $typeData.AddRange([System.Text.Encoding]::ASCII.GetBytes('grAb'))
    $typeData.AddRange([byte[]](ConvertTo-SHBigEndian ([uint32]$ox)))
    $typeData.AddRange([byte[]](ConvertTo-SHBigEndian ([uint32]$oy)))
    $chunk = New-Object System.Collections.Generic.List[byte]
    $chunk.AddRange([byte[]](ConvertTo-SHBigEndian ([uint32]8)))
    $chunk.AddRange($typeData)
    $chunk.AddRange([byte[]](ConvertTo-SHBigEndian (Get-SHCrc32 $typeData.ToArray())))

    $out = New-Object System.Collections.Generic.List[byte]
    $out.AddRange([byte[]]$Bytes[0..($idat - 1)])
    $out.AddRange($chunk)
    $out.AddRange([byte[]]$Bytes[$idat..($Bytes.Length - 1)])
    return @{ Bytes = $out.ToArray(); Fixed = $true }
}

function Import-SpaceHulkSpritePack {
    # Copies a ready .pk3/.wad into game\sprite_packs (or texture_packs), or converts
    # a .zip of PNG sprites (grAb offsets + single-angle E/F/G frame fixes) into <PackName>.pk3.
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [string]$GameDir,
        [ValidateSet('sprite', 'texture')][string]$Kind = 'sprite',
        [string]$PackName = ''
    )
    if (-not (Test-Path -LiteralPath $Path)) { throw "Pack not found: $Path" }
    $destDir = Get-SHPackDir -GameDir $GameDir -Kind $Kind
    $ext = [System.IO.Path]::GetExtension($Path).ToLowerInvariant()
    if (-not $PackName) { $PackName = [System.IO.Path]::GetFileNameWithoutExtension($Path) }
    $PackName = ($PackName -replace '[\\/:*?"<>|]', '_').Trim()

    $copyReady = {
        param([string]$DestExt)
        $dest = Join-Path $destDir ($PackName + $DestExt)
        if ([System.IO.Path]::GetFullPath($Path) -ne [System.IO.Path]::GetFullPath($dest)) {
            Copy-Item -LiteralPath $Path -Destination $dest -Force
        }
        return [pscustomobject]@{ Name = [System.IO.Path]::GetFileName($dest); Path = $dest; Sprites = 0; OffsetsFixed = 0; FramesRenamed = 0 }
    }
    if ($ext -in @('.pk3', '.wad', '.pk7') -or $Kind -eq 'texture') {
        if ($ext -notin @('.pk3', '.wad', '.pk7', '.zip')) { throw "Unsupported pack type: $ext (use .zip, .pk3 or .wad)" }
        return (& $copyReady $ext)
    }
    if ($ext -ne '.zip') { throw "Unsupported pack type: $ext (use .zip, .pk3 or .wad)" }

    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $src = [System.IO.Compression.ZipFile]::OpenRead($Path)
    try {
        $pngs = @($src.Entries | Where-Object { $_.FullName -match '(?i)\.png$' -and -not $_.FullName.EndsWith('/') })
        if ($pngs.Count -lt 1) {
            $src.Dispose(); $src = $null
            return (& $copyReady '.pk3')
        }

        $items = @()
        foreach ($e in $src.Entries) {
            if ($e.FullName.EndsWith('/') -or $e.FullName.EndsWith('\')) { continue }
            $n = $e.FullName.Replace('\', '/')
            $low = $n.ToLowerInvariant()
            $si = $low.IndexOf('sprites/')
            if ($si -ge 0 -and ($si -eq 0 -or $low[$si - 1] -eq '/')) { $n = $n.Substring($si) }
            elseif ($low.EndsWith('.png')) { $n = 'sprites/' + [System.IO.Path]::GetFileName($n) }
            if ($n -match '(^|/)\.\.(/|$)' -or $n.StartsWith('/')) { continue }
            $items += [pscustomobject]@{ Entry = $e; Name = $n }
        }

        # Single-angle combat/pain frames: <4chars>[EFG][12].png -> 0-angle billboards.
        $names = @{}
        foreach ($it in $items) { $names[$it.Name.ToLowerInvariant()] = $true }
        $renameMap = @{ 'E1' = 'E0'; 'E2' = 'M0'; 'F1' = 'F0'; 'F2' = 'N0'; 'G1' = 'G0' }
        $renamed = 0
        foreach ($it in $items) {
            $leaf = [System.IO.Path]::GetFileName($it.Name)
            if ($leaf -match '^([A-Za-z0-9_]{4})([EFGefg])([12])\.png$') {
                $fr = $Matches[2].ToUpperInvariant(); $rot = $Matches[3]
                $stem = $leaf.Substring(0, 5)
                $dirPart = $it.Name.Substring(0, $it.Name.Length - $leaf.Length)
                $hasRot = $false
                foreach ($rr in 3..8) { if ($names.ContainsKey(($dirPart + $stem + $rr + '.png').ToLowerInvariant())) { $hasRot = $true } }
                if (-not $hasRot) {
                    $it.Name = $dirPart + $leaf.Substring(0, 4) + $renameMap[$fr + $rot] + '.png'
                    $renamed++
                }
            }
        }

        $dest = Join-Path $destDir ($PackName + '.pk3')
        if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Force }
        $fixed = 0
        $written = @{}
        $fs = [System.IO.File]::Open($dest, [System.IO.FileMode]::CreateNew)
        $outZip = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Create)
        try {
            foreach ($it in $items) {
                if ($written.ContainsKey($it.Name.ToLowerInvariant())) { continue }
                $written[$it.Name.ToLowerInvariant()] = $true
                $in = $it.Entry.Open()
                $ms = New-Object System.IO.MemoryStream
                try { $in.CopyTo($ms) } finally { $in.Dispose() }
                $bytes = $ms.ToArray(); $ms.Dispose()
                if ($it.Name -match '(?i)^sprites/.*\.png$') {
                    $res = Repair-SHSpritePng -Bytes $bytes
                    $bytes = [byte[]]$res.Bytes
                    if ($res.Fixed) { $fixed++ }
                }
                $entry = $outZip.CreateEntry($it.Name, [System.IO.Compression.CompressionLevel]::Optimal)
                $os = $entry.Open()
                try { $os.Write($bytes, 0, $bytes.Length) } finally { $os.Dispose() }
            }
        }
        finally { $outZip.Dispose(); $fs.Dispose() }
        return [pscustomobject]@{ Name = [System.IO.Path]::GetFileName($dest); Path = $dest; Sprites = $pngs.Count; OffsetsFixed = $fixed; FramesRenamed = $renamed }
    }
    finally { if ($src) { $src.Dispose() } }
}


# ---------------------------------------------------------------------------
# Sprite preview (Armory & Visuals): load unit sprites straight from packs.
# ---------------------------------------------------------------------------

function Get-SHPreviewRoster {
    # Group: ally / enemy. Loyalist = tinted by the active Chapter like in-game.
    # Pack = sprite prefix inside a Master Pack. Classic = lump in the base game.
    return @(
        @{ Key = 'terminator';  Label = 'Terminator';        Role = 'You / Squad';      Group = 'ally';  Loyalist = $true;  Pack = '';     Classic = 'TMAAA1'; ClassicSrc = 'tc' }
        @{ Key = 'tactical';    Label = 'Tactical Astartes'; Role = 'Ally Marine';     Group = 'ally';  Loyalist = $true;  Pack = 'MARS'; Classic = 'PLAYA1'; ClassicSrc = 'iwad' }
        @{ Key = 'assault';     Label = 'Assault Astartes';  Role = 'Ally Marine';     Group = 'ally';  Loyalist = $true;  Pack = 'ASLT'; Classic = 'PLAYA1'; ClassicSrc = 'iwad' }
        @{ Key = 'devastator';  Label = 'Devastator';        Role = 'Ally Marine';     Group = 'ally';  Loyalist = $true;  Pack = 'MARA'; Classic = 'PLAYA1'; ClassicSrc = 'iwad' }
        @{ Key = 'apothecary';  Label = 'Apothecary';        Role = 'Ally Medic';      Group = 'ally';  Loyalist = $true;  Pack = 'MEDC'; Classic = 'PLAYA1'; ClassicSrc = 'iwad'; Apothecary = $true }
        @{ Key = 'guard';       Label = 'Imperial Guard';    Role = 'Guard Ally';      Group = 'ally';  Loyalist = $false; Pack = 'FLAK'; Classic = 'POSSA1'; ClassicSrc = 'iwad' }
        @{ Key = 'genestealer'; Label = 'Genestealer';       Role = 'Pure Brood';      Group = 'enemy'; Loyalist = $false; Pack = '';     Classic = 'GSAAA1'; ClassicSrc = 'tc' }
        @{ Key = 'neophyte';    Label = 'Cult Neophyte';     Role = 'Cult Uprising';   Group = 'enemy'; Loyalist = $false; Pack = 'CULT'; Classic = 'POSSA1'; ClassicSrc = 'iwad' }
        @{ Key = 'acolyte';     Label = 'Cult Acolyte';      Role = 'Cult Uprising';   Group = 'enemy'; Loyalist = $false; Pack = 'HIVE'; Classic = 'SPOSA1'; ClassicSrc = 'iwad' }
        @{ Key = 'magus';       Label = 'Cult Magus';        Role = 'Cult Psyker';     Group = 'enemy'; Loyalist = $false; Pack = 'PLSG'; Classic = 'CPOSA1'; ClassicSrc = 'iwad' }
        @{ Key = 'traitor';     Label = 'Traitor Marine';    Role = 'Chaos Warband';   Group = 'enemy'; Loyalist = $false; Pack = 'RNGM'; Classic = 'PLAYA1'; ClassicSrc = 'iwad' }
        @{ Key = 'chaoslord';   Label = 'Chaos Lord';        Role = 'Chaos Boss';      Group = 'enemy'; Loyalist = $false; Pack = 'RNGM'; Classic = 'BOSSA1'; ClassicSrc = 'iwad' }
        @{ Key = 'orkboy';      Label = 'Ork Boy';           Role = 'Ork Waaagh';      Group = 'enemy'; Loyalist = $false; Pack = 'ORCB'; Classic = 'SPOSA1'; ClassicSrc = 'iwad' }
        @{ Key = 'orknob';      Label = 'Ork Nob';           Role = 'Ork Elite';       Group = 'enemy'; Loyalist = $false; Pack = 'ORCB'; Classic = 'CPOSA1'; ClassicSrc = 'iwad' }
        @{ Key = 'warboss';     Label = 'Ork Warboss';       Role = 'Ork Boss';        Group = 'enemy'; Loyalist = $false; Pack = 'ORCB'; Classic = 'BOSSA1'; ClassicSrc = 'iwad' }
        @{ Key = 'broodlord';   Label = 'Broodlord';         Role = 'Brood Boss';      Group = 'enemy'; Loyalist = $false; Pack = 'BRUD'; Classic = 'BOSSA1'; ClassicSrc = 'iwad' }
        @{ Key = 'patriarch';   Label = 'Patriarch';         Role = 'Cult Boss';       Group = 'enemy'; Loyalist = $false; Pack = 'BRUD'; Classic = 'BOS2A1'; ClassicSrc = 'iwad' }
        @{ Key = 'broodnest';   Label = 'Brood Nest';        Role = 'Purge Target';    Group = 'enemy'; Loyalist = $false; Pack = 'EGGS'; Classic = 'TBLUA0'; ClassicSrc = 'iwad' }
    )
}

function Get-SHArchiveEntryBytes {
    param([string]$Archive, [string]$Pattern)
    if (-not $Archive -or -not (Test-Path -LiteralPath $Archive)) { return $null }
    if ($Archive -match '(?i)\.wad$') {
        $fs = [System.IO.File]::OpenRead($Archive)
        try {
            $br = New-Object System.IO.BinaryReader($fs)
            [void]$br.ReadBytes(4)
            $n = $br.ReadInt32(); $off = $br.ReadInt32()
            $fs.Position = $off
            for ($i = 0; $i -lt $n; $i++) {
                $p = $br.ReadInt32(); $s = $br.ReadInt32()
                $nm = [System.Text.Encoding]::ASCII.GetString($br.ReadBytes(8)).TrimEnd([char]0)
                if ($nm -match $Pattern) {
                    $here = $fs.Position
                    $fs.Position = $p
                    $bytes = $br.ReadBytes($s)
                    $fs.Position = $here
                    return ,$bytes
                }
            }
        }
        finally { $fs.Close() }
        return $null
    }
    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [System.IO.Compression.ZipFile]::OpenRead($Archive)
    try {
        foreach ($e in $zip.Entries) {
            $leaf = ($e.FullName -replace '\\', '/')
            if ($leaf -match '(?i)brightmaps/') { continue }
            $leaf = $leaf.Substring($leaf.LastIndexOf('/') + 1)
            if ($leaf -match $Pattern) {
                $ms = New-Object System.IO.MemoryStream
                $st = $e.Open()
                try { $st.CopyTo($ms) } finally { $st.Dispose() }
                return ,$ms.ToArray()
            }
        }
    }
    finally { $zip.Dispose() }
    return $null
}

function Get-SHDoomPalette {
    param([string]$GameDir)
    if ((Get-Variable -Scope Script -Name SHDoomPalette -ErrorAction SilentlyContinue) -and $script:SHDoomPalette) { return ,$script:SHDoomPalette }
    $iwad = Join-Path $GameDir 'freedoom2.wad'
    $pal = Get-SHArchiveEntryBytes -Archive $iwad -Pattern '^PLAYPAL$'
    if (-not $pal -or $pal.Length -lt 768) {
        $pal = New-Object byte[] 768
        for ($i = 0; $i -lt 256; $i++) { $pal[$i * 3] = $i; $pal[$i * 3 + 1] = $i; $pal[$i * 3 + 2] = $i }
    }
    $script:SHDoomPalette = $pal
    return ,$pal
}

function ConvertFrom-SHDoomPatch {
    # Decodes a Doom picture-format lump into a 32bpp ARGB bitmap.
    param([byte[]]$Data, [byte[]]$Palette)
    if (-not $Data -or $Data.Length -lt 8) { return $null }
    $w = [BitConverter]::ToInt16($Data, 0)
    $h = [BitConverter]::ToInt16($Data, 2)
    if ($w -le 0 -or $h -le 0 -or $w -gt 4096 -or $h -gt 4096) { return $null }
    $bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($x = 0; $x -lt $w; $x++) {
        $co = [BitConverter]::ToInt32($Data, 8 + 4 * $x)
        if ($co -lt 0 -or $co -ge $Data.Length) { continue }
        $p = $co
        while ($p -lt $Data.Length -and $Data[$p] -ne 255) {
            $top = [int]$Data[$p]
            $len = [int]$Data[$p + 1]
            for ($k = 0; $k -lt $len; $k++) {
                $y = $top + $k
                $idx = [int]$Data[$p + 3 + $k]
                if ($y -ge 0 -and $y -lt $h) {
                    $bmp.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(255, $Palette[$idx * 3], $Palette[$idx * 3 + 1], $Palette[$idx * 3 + 2]))
                }
            }
            $p += $len + 4
        }
    }
    return $bmp
}

function ConvertFrom-SHImageBytes {
    param([byte[]]$Data, [string]$GameDir)
    if (-not $Data -or $Data.Length -lt 8) { return $null }
    $isPng = ($Data[0] -eq 0x89 -and $Data[1] -eq 0x50)
    $isJpg = ($Data[0] -eq 0xFF -and $Data[1] -eq 0xD8)
    if ($isPng -or $isJpg) {
        $ms = New-Object System.IO.MemoryStream(,$Data)
        $img = [System.Drawing.Image]::FromStream($ms)
        try {
            # Copy so the bitmap no longer depends on the stream.
            $bmp = New-Object System.Drawing.Bitmap($img.Width, $img.Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
            $g = [System.Drawing.Graphics]::FromImage($bmp)
            try { $g.DrawImage($img, 0, 0, $img.Width, $img.Height) } finally { $g.Dispose() }
            return $bmp
        }
        finally { $img.Dispose(); $ms.Dispose() }
    }
    return (ConvertFrom-SHDoomPatch -Data $Data -Palette (Get-SHDoomPalette -GameDir $GameDir))
}

function Get-SHChapterTint {
    # Mirrors the in-game chapter recolor. Returns $null when no tint applies
    # (Deathwing / Classic), otherwise dark/light luminance multipliers.
    param([System.Collections.IDictionary]$Visuals)
    $chRaw = if ($Visuals -is [System.Collections.IDictionary] -and $Visuals.Contains('chapter')) { $Visuals['chapter'] } elseif ($null -ne $Visuals.PSObject.Properties['chapter']) { $Visuals.chapter } else { 'ultramarines' }
    $choice = Get-SHChapterChoice ([string]$chRaw)
    if ([bool]$choice.Classic) { return $null }
    if ([bool]$choice.Custom) {
        $hex = if ($choice.Key -ne 'custom' -and $choice.Armor) { [string]$choice.Armor } else { [string]$Visuals.customArmorHex }
        $h = $hex.TrimStart('#')
        if ($h -notmatch '^[0-9A-Fa-f]{6}$') { $h = '2E6B3E' }
        $r = [Convert]::ToInt32($h.Substring(0, 2), 16) / 255.0
        $g = [Convert]::ToInt32($h.Substring(2, 2), 16) / 255.0
        $b = [Convert]::ToInt32($h.Substring(4, 2), 16) / 255.0
        return @{ Dark = @(($r * 0.16), ($g * 0.16), ($b * 0.16)); Light = @(([Math]::Min(1.6, $r * 1.15)), ([Math]::Min(1.6, $g * 1.15)), ([Math]::Min(1.6, $b * 1.15))); Custom = $true; Label = [string]$choice.Label }
    }
    $ramps = @{
        dark_angels    = @{ Dark = @(0.02, 0.05, 0.02); Light = @(0.28, 0.62, 0.30) }
        blood_angels   = @{ Dark = @(0.06, 0.01, 0.01); Light = @(0.92, 0.16, 0.12) }
        ultramarines   = @{ Dark = @(0.02, 0.05, 0.14); Light = @(0.22, 0.48, 0.98) }
        space_wolves   = @{ Dark = @(0.05, 0.07, 0.10); Light = @(0.62, 0.74, 0.88) }
        black_templars = @{ Dark = @(0.01, 0.01, 0.01); Light = @(0.28, 0.28, 0.30) }
    }
    $ramp = $ramps[[string]$choice.Key]
    if (-not $ramp) { $ramp = $ramps['dark_angels'] }
    return @{ Dark = $ramp.Dark; Light = $ramp.Light; Custom = $false; Label = [string]$choice.Label }
}

function Copy-SHTintedBitmap {
    # Desaturated luminance ramp, same math as the "0:255=%[dark]:[light]" TRNSLATE entries.
    param([System.Drawing.Bitmap]$Source, $Tint)
    $dest = New-Object System.Drawing.Bitmap($Source.Width, $Source.Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($dest)
    try {
        if ($null -eq $Tint) {
            $g.DrawImage($Source, 0, 0, $Source.Width, $Source.Height)
            return $dest
        }
        # Selective armor-only tint: draw original first, then recolor only low-saturation
        # neutral grey pixels so visors, plasma glows, gold trim, and black outlines remain crisp.
        $g.DrawImage($Source, 0, 0, $Source.Width, $Source.Height)
        $d = $Tint.Dark; $l = $Tint.Light
        $w = $dest.Width; $h = $dest.Height
        $rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
        $bmpData = $dest.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadWrite, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        try {
            $byteCount = [Math]::Abs($bmpData.Stride) * $h
            $bytes = New-Object byte[] $byteCount
            [System.Runtime.InteropServices.Marshal]::Copy($bmpData.Scan0, $bytes, 0, $byteCount)
            for ($i = 0; $i -lt $bytes.Length; $i += 4) {
                $a = $bytes[$i + 3]
                if ($a -lt 24) { continue }
                $bb = [int]$bytes[$i]
                $gg = [int]$bytes[$i + 1]
                $rr = [int]$bytes[$i + 2]
                $maxC = [Math]::Max($rr, [Math]::Max($gg, $bb))
                $minC = [Math]::Min($rr, [Math]::Min($gg, $bb))
                if (($maxC - $minC) -gt 32) { continue }
                $lum = (0.299 * $rr + 0.587 * $gg + 0.114 * $bb) / 255.0
                if ($lum -lt 0.10 -or $lum -gt 0.90) { continue }
                $nr = [int][Math]::Max(0, [Math]::Min(255, [Math]::Round(($d[0] + ($l[0] - $d[0]) * $lum) * 255.0)))
                $ng = [int][Math]::Max(0, [Math]::Min(255, [Math]::Round(($d[1] + ($l[1] - $d[1]) * $lum) * 255.0)))
                $nb = [int][Math]::Max(0, [Math]::Min(255, [Math]::Round(($d[2] + ($l[2] - $d[2]) * $lum) * 255.0)))
                $bytes[$i]     = [byte]$nb
                $bytes[$i + 1] = [byte]$ng
                $bytes[$i + 2] = [byte]$nr
            }
            [System.Runtime.InteropServices.Marshal]::Copy($bytes, 0, $bmpData.Scan0, $byteCount)
        }
        finally { $dest.UnlockBits($bmpData) }
    }
    finally { $g.Dispose() }
    return $dest
}

function Get-SHUnitPreview {
    # Returns @{ Bitmap; Source = 'PACK' | 'CLASSIC'; Missing = bool } for one roster unit.
    # The caller owns and must dispose Bitmap.
    param([string]$GameDir, $Unit, [string]$SpritePack, $Tint)
    if (-not $GameDir) { $GameDir = Get-GzdDefaultGameDir }
    $bytes = $null
    $source = 'CLASSIC'
    # Honor saved Asset Picker overrides so the main Armory preview strip and
    # Full Roster Preview stay 100% in sync with what you picked in the popout.
    $effectivePack = [string]$Unit.Pack
    $forceClassic = $false
    if (Get-Command Read-SHAssetOverrides -ErrorAction SilentlyContinue) {
        try {
            $ovAll = Read-SHAssetOverrides -GameDir $GameDir
            if ($null -ne $ovAll -and $ovAll.Count -gt 0) {
                $uk = ([string]$Unit.Key).ToLowerInvariant()
                $candidates = @($uk)
                switch ($uk) {
                    'terminator' { $candidates += @('all_terminators', 'terminators', 'term_all', 'stormbolter', 'stormbolter_term', 'term_sb') }
                    'genestealer' { $candidates += @('genestealer1', 'stealer') }
                    'neophyte'    { $candidates += @('cult_neophyte') }
                    'acolyte'     { $candidates += @('cult_acolyte') }
                    'magus'       { $candidates += @('cult_magus') }
                    'traitor'     { $candidates += @('traitor_marine', 'chaos_marine') }
                    'chaoslord'   { $candidates += @('chaos_lord') }
                    'orkboy'      { $candidates += @('ork_boy', 'boy') }
                    'orknob'      { $candidates += @('ork_nob', 'nob') }
                    'warboss'     { $candidates += @('ork_warboss') }
                    'broodlord'   { $candidates += @('brood_lord') }
                    'patriarch'   { $candidates += @('cult_patriarch') }
                }
                $hit = $null
                foreach ($ck in $candidates) {
                    if ($ovAll.Contains($ck)) { $hit = $ovAll[$ck]; break }
                }
                if ($null -eq $hit) {
                    # Also match case-insensitively across override keys
                    foreach ($ok in $ovAll.Keys) {
                        $ol = ([string]$ok).ToLowerInvariant()
                        if ($candidates -contains $ol) { $hit = $ovAll[$ok]; break }
                    }
                }
                if ($null -ne $hit -and $null -ne $hit.sprite) {
                    $ovSpr = ([string]$hit.sprite).Trim().ToUpperInvariant()
                    if ($ovSpr -eq 'CLASSIC') {
                        $forceClassic = $true
                        $effectivePack = ''
                    }
                    elseif ($ovSpr) {
                        $effectivePack = $ovSpr
                    }
                }
            }
        } catch { }
    }
    $packPath = Resolve-SHPackPath -GameDir $GameDir -Kind sprite -Name $SpritePack
    if (-not $forceClassic -and $packPath -and $effectivePack) {
        $prefix = $effectivePack
        $frame = if ($prefix -eq 'EGGS') { 'A0' } else { 'A1' }
        $bytes = Get-SHArchiveEntryBytes -Archive $packPath -Pattern ('(?i)^' + $prefix + $frame + '\.(png|jpg)$')
        if (-not $bytes) { $bytes = Get-SHArchiveEntryBytes -Archive $packPath -Pattern ('(?i)^' + $prefix + 'A[1-8]?[A-Z0-9]*\.(png|jpg|lmp)?$') }
        if ($bytes) { $source = 'PACK' }
    }
    if (-not $bytes) {
        $lump = [string]$Unit.Classic
        if ([string]$Unit.ClassicSrc -eq 'tc') {
            $bytes = Get-SHArchiveEntryBytes -Archive (Join-Path $GameDir 'spacehulktest.pk3') -Pattern ('(?i)^' + $lump + '\.(png)?$')
        }
        if (-not $bytes) {
            $bytes = Get-SHArchiveEntryBytes -Archive (Join-Path $GameDir 'freedoom2.wad') -Pattern ('(?i)^' + $lump + '$')
        }
        $source = 'CLASSIC'
    }
    $bmp = $null
    try { $bmp = ConvertFrom-SHImageBytes -Data $bytes -GameDir $GameDir } catch { $bmp = $null }
    if ($null -eq $bmp) {
        return @{ Bitmap = $null; Source = $source; Missing = $true }
    }
    $applyTint = [bool]$Unit.Loyalist -and $null -ne $Tint
    if ($applyTint -and $Unit.ContainsKey('Apothecary') -and [bool]$Unit.Apothecary) { $applyTint = $false }
    if ($applyTint) {
        $tinted = Copy-SHTintedBitmap -Source $bmp -Tint $Tint
        $bmp.Dispose()
        $bmp = $tinted
    }
    return @{ Bitmap = $bmp; Source = $source; Missing = $false }
}

# ---------------------------------------------------------------------------
# 30k / 40k lore battle favorite seeds
# ---------------------------------------------------------------------------

function Get-SHDefaultLoreSeeds {
    $stamp = '2026-12-28T00:00:00'
    $rows = New-Object System.Collections.Generic.List[object]
        # label, seed, biome, missionMode, faction, force, guard, loadout, swarm, lighting, mutator, mapSize, mood, squad, stance, director, boss, class, stages, power
    $rows.Add((@('[30k] Isstvan III - Choral City',            '300301', 'Darktide Cathedral',      4, 3, 2, 1, 0, 2, 'Dim Gothic',  0, 'Large',    'Grimdark',    4, 0, $true,  0, 'Tactical Terminator',   1, 1)))
    $rows.Add((@('[30k] Isstvan V - Drop Site Massacre',       '300305', 'Breached Void Deck',      6, 3, 2, 0, 1, 3, 'Pitch Black', 3, 'Massive',  'Pitch Black', 5, 1, $true,  1, 'Heavy Terminator',      1, 1)))
    $rows.Add((@('[30k] Calth - Underworld Arcologies',        '300306', 'Sump & Coolant Tunnels',  2, 3, 1, 0, 2, 2, 'Pitch Black', 1, 'Standard', 'Pitch Black', 3, 0, $true,  0, 'Tactical Terminator',   1, 1)))
    $rows.Add((@('[30k] Signus Prime - Cathedral of the Mark', '300307', 'Darktide Cathedral',      5, 2, 0, 0, 3, 2, 'Dim Gothic',  0, 'Large',    'Grimdark',    4, 1, $true,  1, 'Librarian Terminator',  1, 1)))
    $rows.Add((@('[30k] Prospero - Burning of Tizca',          '300308', 'Warp-Tainted Basilica',   3, 3, 2, 0, 3, 2, 'Classic Lit', 0, 'Large',    'Standard',    4, 0, $true,  0, 'Librarian Terminator',  3, 1)))
    $rows.Add((@('[30k] Siege of Terra - Eternity Gate',       '300309', 'Hive Spire Fortress',     4, 3, 2, 1, 1, 3, 'Dim Gothic',  4, 'Massive',  'Grimdark',    5, 2, $true,  1, 'Heavy Terminator',      1, 1)))
    $rows.Add((@('[30k] Battle of Phall - Iron Cage Boarding', '300310', 'Space Hulk Corridors',    2, 3, 0, 0, 0, 1, 'Dim Gothic',  0, 'Compact',  'Default',     3, 0, $true,  0, 'Tactical Terminator',   1, 1)))
    $rows.Add((@('[30k] Tallarn - Armored Vaults',             '300311', 'Reactor Vertical',        6, 3, 1, 1, 1, 2, 'Classic Lit', 0, 'Standard', 'Bright',      3, 1, $false, 0, 'Tactical Terminator',   1, 1)))
    $rows.Add((@('[40k] Sin of Damnation - Hulk Classic',      '400001', 'Space Hulk Corridors',    2, 0, 0, 0, 0, 1, 'Dim Gothic',  0, 'Auto',     'Default',     3, 0, $true,  0, 'Tactical Terminator',   1, 1)))
    $rows.Add((@('[40k] Olethros - Deathwing Boarding',        '400002', 'Mixed Hulk',              2, 0, 0, 0, 0, 2, 'Pitch Black', 1, 'Standard', 'Pitch Black', 3, 0, $true,  0, 'Tactical Terminator',   3, 1)))
    $rows.Add((@('[40k] Battle for Macragge - Polar Fortress', '400003', 'Hive Spire Fortress',     4, 0, 2, 0, 1, 3, 'Pitch Black', 0, 'Large',    'Grimdark',    4, 2, $true,  1, 'Heavy Terminator',      1, 1)))
    $rows.Add((@('[40k] Armageddon - Helsreach Docks',         '400004', 'Landing Bay',             6, 4, 2, 1, 1, 2, 'Classic Lit', 0, 'Large',    'Bright',      4, 0, $true,  0, 'Tactical Terminator',   1, 1)))
    $rows.Add((@('[40k] Rynn''s World - Crimson Fists Stand',  '400005', 'Ork Scrap-Hulk',          4, 4, 1, 0, 2, 3, 'Dim Gothic',  2, 'Standard', 'Grimdark',    3, 2, $true,  1, 'Heavy Terminator',      1, 1)))
    $rows.Add((@('[40k] Fall of Cadia - Kasr Kraf',            '400006', 'Breached Void Deck',      6, 3, 2, 1, 1, 3, 'Dim Gothic',  3, 'Massive',  'Standard',    5, 1, $true,  1, 'Tactical Terminator',   1, 1)))
    $rows.Add((@('[40k] Vigilus - Genestealer Uprising',       '400007', 'Hive Underdeck',          2, 1, 2, 0, 2, 2, 'Dim Gothic',  0, 'Standard', 'Default',     4, 0, $true,  0, 'Apothecary Terminator', 1, 1)))
    $rows.Add((@('[40k] Devastation of Baal - Arx Angelicum',  '400008', 'Cathedral Nave',          1, 0, 0, 0, 3, 3, 'Pitch Black', 2, 'Large',    'Pitch Black', 3, 1, $true,  1, 'Librarian Terminator',  1, 1)))
    $rows.Add((@('[40k] Siege of Vraks - Under-Tunnels',       '400009', 'Promethium Foundry',      3, 3, 1, 1, 2, 2, 'Dim Gothic',  2, 'Standard', 'Grimdark',    3, 2, $true,  0, 'Apothecary Terminator', 1, 1)))
    $rows.Add((@('[40k] Octarius - Keltor Bio-Hulk',           '400010', 'Ork Scrap-Hulk',          0, 4, 2, 0, 1, 3, 'Classic Lit', 0, 'Large',    'Standard',    4, 1, $true,  1, 'Heavy Terminator',      1, 1)))
    $rows.Add((@('[40k] Badab War - Badab Primaris Breach',    '400011', 'Promethium Foundry',      5, 3, 1, 0, 3, 2, 'Classic Lit', 3, 'Standard', 'Bright',      2, 1, $true,  1, 'Apothecary Terminator', 1, 0)))
    $rows.Add((@('[40k] Fenris - Fang Depths',                 '400012', 'Cathedral Nave',          3, 2, 0, 0, 0, 2, 'Dim Gothic',  0, 'Auto',     'Default',     3, 0, $true,  0, 'Librarian Terminator',  3, 1)))
    $out = New-Object System.Collections.Generic.List[object]
    foreach ($r in $rows) {
        $out.Add([ordered]@{
            label           = [string]$r[0]
            seed            = [string]$r[1]
            biome           = [string]$r[2]
            mode            = 'Skirmish'
            missionMode     = [int]$r[3]
            enemyFaction    = [int]$r[4]
            forceType       = [int]$r[5]
            guardAllies     = [int]$r[6]
            chapter         = 0
            loadout         = [int]$r[7]
            swarm           = [int]$r[8]
            lighting        = [string]$r[9]
            mutator         = [int]$r[10]
            mapSize         = [string]$r[11]
            lightingMood    = [string]$r[12]
            squadSize       = [int]$r[13]
            squadStance     = [int]$r[14]
            aiDirector      = [bool]$r[15]
            bossIntensity   = [int]$r[16]
            playerClass     = [string]$r[17]
            operationStages = [int]$r[18]
            powerOutages    = [int]$r[19]
            lore            = 1
            sector          = 0
            savedAt         = $stamp
        })
    }
    return ,$out
}

function Merge-SHLoreSeeds {
    # Adds any missing lore battles (matched by label) and keeps every user favorite.
    param([string]$GameDir)
    $favs = Read-FavoriteSeeds -GameDir $GameDir
    $have = @{}
    foreach ($f in $favs) { $have[([string]$f.label).Trim().ToLowerInvariant()] = $true }
    $added = 0
    $lore = New-Object System.Collections.Generic.List[object]
    foreach ($s in (Get-SHDefaultLoreSeeds)) {
        if (-not $have.ContainsKey(([string]$s.label).ToLowerInvariant())) { $lore.Add($s); $added++ }
    }
    # Lore battles first, then the user's own favorites.
    $merged = New-Object System.Collections.Generic.List[object]
    foreach ($s in (Get-SHDefaultLoreSeeds)) {
        $key = ([string]$s.label).ToLowerInvariant()
        $existing = $null
        foreach ($f in $favs) { if (([string]$f.label).Trim().ToLowerInvariant() -eq $key) { $existing = $f; break } }
        if ($null -ne $existing) { $merged.Add($existing) } else { $merged.Add($s) }
    }
    foreach ($f in $favs) {
        $key = ([string]$f.label).Trim().ToLowerInvariant()
        $isLore = $false
        foreach ($s in (Get-SHDefaultLoreSeeds)) { if (([string]$s.label).ToLowerInvariant() -eq $key) { $isLore = $true; break } }
        if (-not $isLore) { $merged.Add($f) }
    }
    if ($added -gt 0) { Save-FavoriteSeeds -GameDir $GameDir -List $merged }
    return $added
}

$script:SHAssetPickerLib = Join-Path $PSScriptRoot 'AssetPicker.ps1'
if (Test-Path -LiteralPath $script:SHAssetPickerLib) { . $script:SHAssetPickerLib }
