# Download or reuse the official Project Reality: BF2 standalone installer,
# run setup, and put a Project Reality BF2 icon on the desktop.
[CmdletBinding()]
param(
    [string]$InstallPath,
    [string]$InstallerPath,
    [switch]$AcceptTos,
    [switch]$SkipDownload,
    [switch]$SkipInstaller,
    [switch]$UseDownloadAssistant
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

function Write-Prbf2SetupFailure {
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
    Write-Host "Log: $script:Prbf2SetupLog"
}

try {
$common = Join-Path $PSScriptRoot 'lib\Common.ps1'
if ($env:OS -eq 'Windows_NT') {
    try {
        Unblock-File -LiteralPath $common -ErrorAction SilentlyContinue
        Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue
    }
    catch {
        Write-Verbose $_.Exception.Message
    }
}
. $common

function Confirm-Prbf2Terms {
    param([switch]$Accepted)
    Write-Host @"

Project Reality: BF2 is the free standalone game from the Project Reality team.
This setup uses the official v1.9.0.0 installer listed at:

  $($script:Prbf2DownloadsPage)

The official page lists a torrent and a ModDB HTTPS mirror. It does not
publish an MD5 or SHA-256 for the 13.89 GB installer. Setup checks the
official torrent file and, when the unpacked installer folder is present,
the file sizes from that torrent.

The installer is about 13.9 GB. The installed game is about 20-25 GB.
Keep at least 40 GB free.

"@
    if ($Accepted) { return }
    if ([Console]::IsInputRedirected) {
        throw 'Re-run with -AcceptTos to confirm the Project Reality: BF2 download.'
    }
    $answer = Read-Host 'Type YES to download and install Project Reality: BF2'
    if ($answer -ne 'YES') { throw 'Installation cancelled.' }
}

function Install-Prbf2Shortcut {
    param(
        [string]$Name,
        [string]$ExePath
    )
    $desktop = [Environment]::GetFolderPath('Desktop')
    if (-not $desktop) { throw 'Could not find the Desktop folder.' }
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut((Join-Path $desktop "$Name.lnk"))
    $shortcut.TargetPath = $ExePath
    $shortcut.WorkingDirectory = (Split-Path -Parent $ExePath)
    $shortcut.WindowStyle = 1
    $shortcut.Description = $Name
    $shortcut.IconLocation = "$ExePath,0"
    $shortcut.Save()
}

function Get-Prbf2InstallerFromPath {
    param([string]$Path)
    if (-not $Path) { return $null }
    $full = [System.IO.Path]::GetFullPath($Path)
    if (-not (Test-Path -LiteralPath $full)) {
        throw "Installer path not found: $full"
    }
    if (Test-Path -LiteralPath $full -PathType Leaf) {
        $leaf = Split-Path -Leaf $full
        if ($leaf -match '(?i)\.zip$') {
            if ($script:Prbf2ModDbZipSize -gt 0) {
                $len = (Get-Item -LiteralPath $full).Length
                if ($len -ne $script:Prbf2ModDbZipSize) {
                    Write-Prbf2Log "Zip size is $len bytes. ModDB lists $($script:Prbf2ModDbZipSize) bytes for $($script:Prbf2ModDbZipName)."
                }
            }
            $extract = Join-Path (Get-Prbf2CacheDir) 'installer'
            Write-Prbf2Log "Extracting $full"
            Expand-Prbf2Zip -Zip $full -Destination $extract
            $folder = Find-Prbf2InstallerFolder $extract
            if (-not $folder) { throw "The zip did not contain setup.exe and the setup-*.bin files." }
            return $folder
        }
        if ($leaf -match '(?i)^setup\.exe$') {
            return (Split-Path -Parent $full)
        }
        throw "InstallerPath must be a zip, a folder with setup.exe, or setup.exe itself."
    }
    $folder = Find-Prbf2InstallerFolder $full
    if ($folder) { return $folder }
    $setup = Find-Prbf2SetupExe $full
    if ($setup) { return (Split-Path -Parent $setup) }
    throw "Could not find setup.exe under $full"
}

function Get-Prbf2InstallerByTorrent {
    $cache = Get-Prbf2CacheDir
    $torrent = Join-Path $cache $script:Prbf2TorrentName
    Get-Prbf2VerifiedFile -Destination $torrent -Size $script:Prbf2TorrentSize -Sha256 $script:Prbf2TorrentSha256 -Url $script:Prbf2TorrentUrl
    $client = Find-Prbf2TorrentClient
    if (-not $client) { return $null }
    $dest = Join-Path $cache 'torrent'
    if (-not (Test-Path -LiteralPath $dest)) {
        New-Item -ItemType Directory -Force -Path $dest | Out-Null
    }
    $leaf = Split-Path -Leaf $client
    Write-Prbf2Log "Downloading the official torrent payload with $leaf. This is about 13.9 GB."
    if ($leaf -match '(?i)aria2c') {
        & $client --seed-time=0 --dir=$dest --continue=true $torrent
        if ($LASTEXITCODE -ne 0) { throw 'aria2c did not finish the torrent download.' }
    }
    elseif ($leaf -match '(?i)qbittorrent') {
        Write-Prbf2Log 'qBittorrent is installed. Opening the official torrent. Leave qBittorrent running until the folder finishes.'
        Start-Process -FilePath $client -ArgumentList "`"$torrent`"" | Out-Null
        if ([Console]::IsInputRedirected) {
            throw 'qBittorrent was started. Re-run setup with -InstallerPath pointing at the finished prbf2_1.9.0.0_full folder.'
        }
        Read-Host 'Press Enter after qBittorrent finishes downloading prbf2_1.9.0.0_full' | Out-Null
        $guess = @(
            (Join-Path $dest 'prbf2_1.9.0.0_full')
            (Join-Path $env:USERPROFILE 'Downloads\prbf2_1.9.0.0_full')
            (Join-Path $cache 'torrent\prbf2_1.9.0.0_full')
        )
        foreach ($g in $guess) {
            $folder = Find-Prbf2InstallerFolder $g
            if ($folder) { return $folder }
        }
        throw 'Could not find the finished torrent folder. Re-run with -InstallerPath.'
    }
    else {
        return $null
    }
    return (Find-Prbf2InstallerFolder $dest)
}

function Get-Prbf2InstallerByAssistant {
    $cache = Get-Prbf2CacheDir
    $exe = Join-Path $cache $script:Prbf2AssistantName
    Get-Prbf2VerifiedFile -Destination $exe -Size $script:Prbf2AssistantSize -Sha256 $script:Prbf2AssistantSha256 -Url $script:Prbf2AssistantUrl
    Write-Prbf2Log 'Starting the official PR Download Assistant. It uses the torrent protocol.'
    $proc = Start-Process -FilePath $exe -Wait -PassThru
    if ($proc.ExitCode -ne 0) {
        Write-Prbf2Log "Download Assistant exited with code $($proc.ExitCode)."
    }
    $guess = @(
        (Join-Path $cache 'torrent')
        (Join-Path $env:USERPROFILE 'Downloads')
        (Join-Path $env:USERPROFILE 'Downloads\prbf2_1.9.0.0_full')
        $cache
    )
    foreach ($g in $guess) {
        $folder = Find-Prbf2InstallerFolder $g
        if ($folder) { return $folder }
    }
    if ([Console]::IsInputRedirected) {
        throw 'Download Assistant finished without a detected installer folder. Re-run with -InstallerPath.'
    }
    $typed = Read-Host 'Paste the folder that contains setup.exe'
    return (Get-Prbf2InstallerFromPath $typed)
}

if (-not (Get-Command curl.exe -ErrorAction SilentlyContinue)) {
    throw 'curl.exe is required. It is included with Windows 10 and later.'
}

if ($InstallPath) {
    $destination = [System.IO.Path]::GetFullPath($InstallPath)
}
else {
    $existing = Find-Prbf2ExistingInstall -Preferred ''
    if ($existing) {
        $destination = $existing
    }
    else {
        $destination = Get-Prbf2DefaultGameDir
    }
}

[void](Test-Prbf2DiskSpace -Path $destination)

$already = Test-Prbf2Install $destination
if (-not $already) {
    $found = Find-Prbf2ExistingInstall -Preferred $destination
    if ($found) {
        $destination = $found
        $already = $true
    }
}

if (-not $already) {
    Confirm-Prbf2Terms -Accepted:$AcceptTos
    $installerFolder = $null
    if ($InstallerPath) {
        $installerFolder = Get-Prbf2InstallerFromPath $InstallerPath
    }
    elseif (-not $SkipDownload) {
        $cache = Get-Prbf2CacheDir
        if (-not (Test-Path -LiteralPath $cache)) {
            New-Item -ItemType Directory -Force -Path $cache | Out-Null
        }
        if ($UseDownloadAssistant) {
            $installerFolder = Get-Prbf2InstallerByAssistant
        }
        else {
            $installerFolder = Get-Prbf2InstallerByTorrent
            if (-not $installerFolder) {
                Write-Prbf2Log 'No torrent client was found. Using the official Download Assistant.'
                Write-Prbf2Log "HTTPS mirror page: $($script:Prbf2ModDbPage)"
                Write-Prbf2Log 'If you already downloaded the ModDB zip, re-run with -InstallerPath pointing at that zip or the extracted folder.'
                $installerFolder = Get-Prbf2InstallerByAssistant
            }
        }
    }
    else {
        throw 'The game is not installed. Pass -InstallerPath or allow the download.'
    }

    if (-not $installerFolder) {
        throw 'Could not find the unpacked installer folder with setup.exe.'
    }
    if (Test-Prbf2InstallerFolder $installerFolder) {
        Write-Prbf2Log "Installer folder matches the official torrent file sizes: $installerFolder"
    }
    else {
        Write-Prbf2Log "Installer folder is missing some official torrent files or sizes: $installerFolder"
        Write-Prbf2Log 'Setup will still run setup.exe. Prefer a complete official download if the installer fails.'
    }

    $setupExe = Join-Path $installerFolder 'setup.exe'
    if (-not (Test-Path -LiteralPath $setupExe)) {
        throw "setup.exe was not found in $installerFolder"
    }
    if (-not $SkipInstaller) {
        if (-not (Test-Path -LiteralPath $destination)) {
            New-Item -ItemType Directory -Force -Path $destination | Out-Null
        }
        Write-Prbf2Log "Starting $setupExe"
        Write-Prbf2Log "Install Project Reality: BF2 into: $destination"
        Write-Prbf2Log 'PR:BF2 cannot share a folder with retail Battlefield 2.'
        $proc = Start-Process -FilePath $setupExe -WorkingDirectory $installerFolder -Wait -PassThru
        if ($proc.ExitCode -ne 0) {
            throw "setup.exe exited with code $($proc.ExitCode)."
        }
    }
}

$install = Find-Prbf2ExistingInstall -Preferred $destination
if (-not $install) {
    if (Get-Prbf2LauncherPath $destination) {
        $install = $destination
    }
}
if (-not $install) {
    throw "PRLauncher.exe was not found. Install the game, then re-run setup. Log: $script:Prbf2SetupLog"
}

$launcher = Get-Prbf2LauncherPath $install
if (-not $launcher) {
    throw "PRLauncher.exe was not found in $install. Start the game with the PR Launcher, not BF2.exe."
}

$envFile = Join-Path (Get-Prbf2ConfigDir) 'local.env'
$script:LocalConf['PRBF2_INSTALL'] = $install
Write-Prbf2LocalEnv -Path $envFile

Install-Prbf2Shortcut -Name 'Project Reality BF2' -ExePath $launcher

Write-Host @"

Desktop icon:
  Project Reality BF2   starts PRLauncher.exe. Do not start BF2.exe.

Create an offline profile in the launcher:
  Play offline, then Manage Profiles, then create an offline profile.
  Local Co-op does not need a PR online account.

Then run configure-coop-bots.cmd, start the launcher, and pick Co-operative.

Game folder: $install
Launcher:    $launcher
Log:         $script:Prbf2SetupLog
"@
}
catch {
    Write-Prbf2SetupFailure $_
    exit 1
}
finally {
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
}
