# Shared helpers for the GZDoom Aliens / Space Hulk install on Windows.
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

# Official ModDB zip. Size and MD5 are from the ModDB file page.
# SHA-256 was computed from that zip on 25 December 2026.
$script:GzdAliensZipName = 'ALIENS_ERADICATION_TC_2_0.zip'
$script:GzdAliensZipSize = [int64]184818943
$script:GzdAliensZipMd5 = '7bf8b006da143b1f175543f5965c8dca'
$script:GzdAliensZipSha256 = 'e26cdba6690d10c652a87f7dc19c22b46e3e7c8e828e86095244c2c457b81199'
$script:GzdAliensPk3Name = 'ALIENS_ERADICATION_TC_2_0.pk3'
$script:GzdAliensPk3Size = [int64]122421810
$script:GzdAliensPk3Sha256 = 'f3f5cbafd0ee6ae8a66753c0664cd13c932cd5c3db7c3c702b1814ccd8547d80'
$script:GzdAliensWadName = 'ERADICATION_MAPSET_2_0.wad'
$script:GzdAliensWadSize = [int64]104056094
$script:GzdAliensWadSha256 = '26f149aa6245bb115b6a9ad8f40b116727468526d7741992ee82fa56e6269b87'
$script:GzdAliensModDbPage = 'https://www.moddb.com/mods/aliens-eradication-tc/downloads/aliens-eradication-tc-20'
$script:GzdAliensModDbStart = 'https://www.moddb.com/downloads/start/221330'
$script:GzdAliensItchPage = 'https://miimoka.itch.io/aliens-eradication-fireteam-edition'
# GitHub redistributes the same unmodified pk3 and wad. Used only when
# ModDB blocks a scripted download.
$script:GzdAliensGithubUrl = 'https://github.com/scandro1d/AliensEradication/releases/download/v1.0/AliensEradication.zip'
$script:GzdAliensGithubSize = [int64]251213882
$script:GzdAliensGithubSha256 = '3abf34e0f805d7e11dbfd3a73ce5e37726f95efef26eac78207267c749efb1c9'
$script:GzdAliensGithubName = 'AliensEradication.zip'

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
        AliensMap = 'MAP01'
        HulkMap   = 'MAP04'
        Aliens    = $true
        Hulk      = $true
    }
    d2twid = @{
        Title     = 'Doom II The Way Id Did'
        ZipName   = 'd2twid.zip'
        WadName   = 'D2TWID.wad'
        Size      = [int64]1964344
        Sha256    = 'e5ef240143640e537ab5b47239967ec9e70ba84a314ee40d3a2acb66757aed32'
        Path      = 'levels/doom2/megawads/d2twid.zip'
        AliensMap = 'MAP01'
        HulkMap   = 'MAP04'
        Aliens    = $true
        Hulk      = $true
    }
    doomedinspace = @{
        Title     = 'Doomed in SPACE'
        ZipName   = 'd_space_v2.zip'
        WadName   = 'd_space_v2.wad'
        Size      = [int64]7233028
        Sha256    = 'ab50aa5c80c96894a37ed8856f691585e2ac150d5b68d7d06160b58401900b7b'
        Path      = 'levels/doom2/Ports/d-f/d_space_v2.zip'
        AliensMap = 'MAP01'
        HulkMap   = 'MAP04'
        Aliens    = $true
        Hulk      = $true
    }
    sargasso = @{
        Title     = 'Sargasso'
        ZipName   = 'sargasso.zip'
        WadName   = 'sargasso.wad'
        Size      = [int64]6344082
        Sha256    = '3305350dfd5db4187a6188e38fc49fca9aa646d25aeac5b9785c986d0c91c0d1'
        Path      = 'levels/doom2/Ports/s-u/sargasso.zip'
        AliensMap = 'MAP01'
        HulkMap   = 'MAP04'
        Aliens    = $false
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
        '# Generated by gzdoom-aliens-spacehulk setup. Do not commit this file.'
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
        [string]$UserAgent = 'gzdoom-aliens-spacehulk'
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
    Invoke-GzdDownload -Url $ApiUrl -Destination $tmp -UserAgent 'gzdoom-aliens-spacehulk'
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

function Test-GzdAliens {
    param([string]$GameDir)
    $pk3 = Join-Path $GameDir $script:GzdAliensPk3Name
    $wad = Join-Path $GameDir $script:GzdAliensWadName
    return ((Test-Path -LiteralPath $pk3) -and (Test-Path -LiteralPath $wad))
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

function Install-GzdAliensFromZip {
    param(
        [string]$Zip,
        [string]$GameDir
    )
    $stage = Join-Path (Get-GzdCacheDir) 'aliens-extract'
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    Expand-GzdZip -Zip $Zip -Destination $stage
    $pk3 = Find-GzdFile -Root $stage -FileName $script:GzdAliensPk3Name
    $wad = Find-GzdFile -Root $stage -FileName $script:GzdAliensWadName
    if (-not $pk3 -or -not $wad) {
        throw "The Aliens zip did not contain $($script:GzdAliensPk3Name) and $($script:GzdAliensWadName)."
    }
    if ((Get-GzdFileHashHex $pk3) -ne $script:GzdAliensPk3Sha256) {
        throw "$($script:GzdAliensPk3Name) did not match the official checksum."
    }
    if ((Get-GzdFileHashHex $wad) -ne $script:GzdAliensWadSha256) {
        throw "$($script:GzdAliensWadName) did not match the official checksum."
    }
    Copy-GzdIfNeeded -Source $pk3 -Destination (Join-Path $GameDir $script:GzdAliensPk3Name)
    Copy-GzdIfNeeded -Source $wad -Destination (Join-Path $GameDir $script:GzdAliensWadName)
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
        foreach ($need in @('zscript.txt', 'mapinfo.txt', 'keyconf.txt', 'cvarinfo.txt', 'SNDINFO', 'zscript/squad_ai.zs', 'zscript/hud.zs', 'zscript/mission.zs', 'zscript/safe_terminators.zs', 'sounds/vox/syl_a.wav')) {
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
        [ValidateSet('aliens', 'spacehulk')][string]$Mode,
        [string]$MapPack = '',
        [string[]]$Extras = @()
    )
    $files = New-Object System.Collections.Generic.List[string]
    $warp = ''
    if ($Mode -eq 'aliens') {
        if (-not $MapPack) { $MapPack = 'eradication' }
        $pk3 = Join-Path $GameDir $script:GzdAliensPk3Name
        if (-not (Test-Path -LiteralPath $pk3)) { throw "Aliens Eradication is not installed. Run windows\setup.ps1." }
        $files.Add($pk3)
        if ($MapPack -eq 'eradication') {
            $wad = Join-Path $GameDir $script:GzdAliensWadName
            if (-not (Test-Path -LiteralPath $wad)) { throw "The Eradication mapset is missing. Run windows\setup.ps1." }
            $files.Add($wad)
            $warp = 'MAP01'
        }
        elseif ($MapPack -eq 'freedoom2') {
            $warp = 'MAP01'
        }
        else {
            if (-not $script:GzdMapPacks.ContainsKey($MapPack)) { throw "Unknown map pack: $MapPack" }
            $pack = $script:GzdMapPacks[$MapPack]
            if (-not $pack.Aliens) { throw "$($pack.Title) is not wired for Aliens Eradication." }
            $wad = Join-Path (Join-Path $GameDir 'maps') $pack.WadName
            if (-not (Test-Path -LiteralPath $wad)) { throw "$($pack.Title) is not installed. Run windows\setup.ps1." }
            $files.Add($wad)
            $warp = [string]$pack.AliensMap
        }
    }
    else {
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
        [ValidateSet('aliens', 'spacehulk')][string]$Mode,
        [string]$MapPack = '',
        [string[]]$Extras = @()
    )
    $iwad = Get-GzdIwad $GameDir
    if (-not $iwad) { throw "freedoom2.wad is missing from $GameDir. Run windows\setup.ps1." }
    $plan = Get-GzdLaunchFiles -GameDir $GameDir -Mode $Mode -MapPack $MapPack -Extras $Extras
    $args = New-Object System.Collections.Generic.List[string]
    $args.Add('-iwad')
    $args.Add($iwad)
    $args.Add('-file')
    foreach ($file in $plan.Files) { $args.Add($file) }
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

function Invoke-GzdGenerateHulk {
    param(
        [string]$GameDir,
        [string]$Seed = ''
    )
    $exe = Get-GzdObsidianExe $GameDir
    if (-not $exe) {
        $exe = Install-GzdObsidian -GameDir $GameDir
    }
    $config = Get-GzdObsidianConfigPath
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
