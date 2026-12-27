# Download UT99 GOTY when needed, apply the latest stable OldUnreal patch,
# open the firewall for ucc.exe, and put start / stop / join shortcuts in the project folder.
[CmdletBinding()]
param(
    [string]$InstallPath,
    [switch]$AcceptTos,
    [switch]$ForceStablePatch,
    [switch]$ShowPasswords
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$script:UTSetupLog = Join-Path $env:LOCALAPPDATA 'ut99-tdm\setup.log'
$logDir = Split-Path -Parent $script:UTSetupLog
if (-not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
}
try { Start-Transcript -Path $script:UTSetupLog -Append | Out-Null } catch {
    Write-Host "Could not write the setup log: $script:UTSetupLog"
}

function Write-UTSetupFailure {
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
    Write-Host "Log: $script:UTSetupLog"
}

try {
Unblock-File -LiteralPath (Join-Path $PSScriptRoot 'lib\Common.ps1') -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

function Test-UTAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-UTAdmin)) {
    Write-UTLog 'Setup needs Administrator so it can install the game and add a firewall rule.'
    # Relaunch setup.cmd so the elevated window stays open on failure.
    $cmdArgs = New-Object System.Collections.Generic.List[string]
    if ($InstallPath) { $cmdArgs.Add("-InstallPath `"$InstallPath`"") }
    if ($AcceptTos) { $cmdArgs.Add('-AcceptTos') }
    if ($ForceStablePatch) { $cmdArgs.Add('-ForceStablePatch') }
    if ($ShowPasswords) { $cmdArgs.Add('-ShowPasswords') }
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
    $elevated = Start-Process -FilePath (Join-Path $PSScriptRoot 'setup.cmd') -ArgumentList ($cmdArgs -join ' ') -Verb RunAs -Wait -PassThru
    if (-not $elevated) { exit 1 }
    exit $elevated.ExitCode
}

function Confirm-UTTerms {
    Write-Host @'

The Epic Games Terms of Service apply to Unreal Tournament:
https://legal.epicgames.com/en-US/epicgames/tos

This setup downloads the GOTY disc image from OldUnreal
(https://files.oldunreal.net/UT_GOTY_CD1.ISO and the files2/files3 mirrors).
archive.org is only a fallback:
https://archive.org/download/ut-goty/UT_GOTY_CD1.iso

Do not use links posted in the reviews on https://archive.org/details/ut-goty.
Those are not the disc.

'@
    if ($AcceptTos) { return }
    $answer = Read-Host 'Type YES to accept the Epic terms and install UT99'
    if ($answer -ne 'YES') { throw 'Installation cancelled.' }
}

function Get-UTCacheDir {
    if ($env:UT_CACHE_DIR) { return $env:UT_CACHE_DIR }
    return (Join-Path $env:LOCALAPPDATA 'ut99-tdm\cache')
}

function Find-UTExisting {
    $config = Get-UTConfigDir
    $envFile = Join-Path $config 'local.env'
    if (Test-Path -LiteralPath $envFile) {
        $saved = @{}
        Read-UTConfFile -Path $envFile -Target $saved
        if ($saved.ContainsKey('UT_INSTALL') -and (Test-UTInstall $saved['UT_INSTALL'])) {
            return [string]$saved['UT_INSTALL']
        }
    }
    if ($InstallPath -and (Test-UTInstall $InstallPath)) {
        return $InstallPath
    }
    foreach ($candidate in (Get-UTInstallCandidates)) {
        if (Test-UTInstall $candidate) { return $candidate }
    }
    return $null
}

function Get-UTFreeBytes {
    param([string]$Path)
    $root = [System.IO.Path]::GetPathRoot($Path)
    $drive = Get-PSDrive -Name ($root.TrimEnd('\').TrimEnd(':')) -ErrorAction SilentlyContinue
    if ($drive) { return [int64]$drive.Free }
    return 0
}

function Install-UTStablePatch {
    param(
        [string]$Destination,
        [switch]$Required
    )
    $patch = Get-UTStablePatch -OperatingSystem windows
    $markerPath = Get-UTPatchMarkerPath $Destination
    $current = ''
    if (Test-Path -LiteralPath $markerPath) {
        $current = (Get-Content -LiteralPath $markerPath -TotalCount 1).Trim()
    }
    if ($current -eq $patch.Tag -and -not $Required) {
        Write-UTLog "Patch $($patch.Tag) is already installed."
        return
    }
    $notes = Join-Path $Destination 'ReleaseNotes.md'
    $looksLikeRc = $false
    if (Test-Path -LiteralPath $notes) {
        $head = Get-Content -LiteralPath $notes -TotalCount 40
        if ($head -match '(?i)release candidate') { $looksLikeRc = $true }
    }
    if ($looksLikeRc -and -not $ForceStablePatch -and -not $Required) {
        Write-UTLog "This folder looks like an OldUnreal release candidate, which is newer than $($patch.Tag)."
        Write-UTLog "Leaving it in place. Re-run with -ForceStablePatch to unpack $($patch.Tag) on top."
        return
    }
    $cache = Get-UTCacheDir
    $archive = Join-Path $cache $patch.Name
    Write-UTLog "Downloading stable patch $($patch.Tag) ($($patch.Name))."
    Get-UTVerifiedFile -Destination $archive -Size $patch.Size -Sha256 $patch.Sha256 -Urls @($patch.Url)
    Write-UTLog "Unpacking $($patch.Name) onto $Destination"
    Expand-UTZip -Zip $archive -Destination $Destination
    Set-Content -LiteralPath $markerPath -Value $patch.Tag -Encoding ascii
    Write-UTLog "Installed OldUnreal patch $($patch.Tag)."
}

function Expand-UTCompressedMaps {
    param([string]$Destination)
    $ucc = Join-Path $Destination 'System\ucc.exe'
    if (-not (Test-Path -LiteralPath $ucc)) {
        throw "ucc.exe was not found in $Destination\System."
    }
    $sys = Split-Path -Parent $ucc
    $compressed = @(Get-ChildItem -LiteralPath (Join-Path $Destination 'Maps') -Filter '*.uz' -ErrorAction SilentlyContinue)
    foreach ($file in $compressed) {
        $outName = $file.Name -replace '\.uz$', ''
        $outPath = Join-Path $Destination "Maps\$outName"
        if (Test-Path -LiteralPath $outPath) {
            Remove-Item -LiteralPath $file.FullName -Force
            continue
        }
        Push-Location $sys
        try {
            & $ucc decompress "..\Maps\$($file.Name)" | Out-Null
        }
        finally {
            Pop-Location
        }
        $produced = Join-Path $sys $outName
        if (Test-Path -LiteralPath $produced) {
            Move-Item -LiteralPath $produced -Destination $outPath -Force
        }
        if (Test-Path -LiteralPath $outPath) {
            Remove-Item -LiteralPath $file.FullName -Force
        }
        else {
            throw "Decompressing $($file.Name) did not produce Maps\$outName"
        }
    }
    $dm = Join-Path $Destination 'Maps\DM-Cybrosis][.unr'
    $dom = Join-Path $Destination 'Maps\DOM-Cybrosis][.unr'
    if ((Test-Path -LiteralPath $dm) -and -not (Test-Path -LiteralPath $dom)) {
        Copy-Item -LiteralPath $dm -Destination $dom
    }
}

function Get-UTSevenZip {
    $candidates = @(
        "$env:ProgramFiles\7-Zip\7z.exe"
        "${env:ProgramFiles(x86)}\7-Zip\7z.exe"
    )
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate)) { return $candidate }
    }
    $cmd = Get-Command 7z.exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

function Install-UTBonusPack {
    param([string]$Archive, [string]$Destination)
    $sevenZip = Get-UTSevenZip
    if (-not $sevenZip) {
        Write-UTLog '7-Zip is not installed, so bonus pack 4 was left in the download cache. The base GOTY maps are enough for this server.'
        return
    }
    $temp = Join-Path ([System.IO.Path]::GetTempPath()) ("ut-bp4-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $temp | Out-Null
    & $sevenZip x -y "-o$temp" $Archive | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-UTLog 'Could not unpack bonus pack 4. The base GOTY maps are enough for this server.'
        return
    }
    $root = Get-UTDiscRoot $temp
    if (-not $root) { $root = $temp }
    Copy-UTTree -Source (Join-Path $root 'Maps') -Destination (Join-Path $Destination 'Maps') -FillOnly
    Copy-UTTree -Source (Join-Path $root 'Textures') -Destination (Join-Path $Destination 'Textures') -FillOnly
    Copy-UTTree -Source (Join-Path $root 'Sounds') -Destination (Join-Path $Destination 'Sounds') -FillOnly
    Copy-UTTree -Source (Join-Path $root 'Music') -Destination (Join-Path $Destination 'Music') -FillOnly
    Remove-Item -LiteralPath $temp -Recurse -Force
}

function Install-UTFresh {
    param([string]$Destination)
    $free = Get-UTFreeBytes $Destination
    if ($free -gt 0 -and $free -lt 3GB) {
        throw "Need about 3 GB free. Found $free bytes."
    }
    $cache = Get-UTCacheDir
    $iso = Join-Path $cache 'UT_GOTY_CD1.iso'
    Write-UTLog 'Downloading the GOTY disc image (about 620 MB). This is the slow part.'
    Get-UTVerifiedFile -Destination $iso -Size $script:UTIsoSize -Sha256 $script:UTIsoSha256 -Md5 $script:UTIsoMd5 -Urls $script:UTIsoUrls
    $bp4 = Join-Path $cache 'utbonuspack4-zip.7z'
    Get-UTVerifiedFile -Destination $bp4 -Size $script:UTBp4Size -Sha256 $script:UTBp4Sha256 -Urls $script:UTBp4Urls
    if (-not (Test-Path -LiteralPath $Destination)) {
        New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    }
    Install-UTStablePatch -Destination $Destination -Required
    Write-UTLog 'Unpacking the disc image.'
    Mount-DiskImage -ImagePath $iso -PassThru | Out-Null
    try {
        $letter = $null
        for ($try = 0; $try -lt 20; $try++) {
            $volume = Get-DiskImage -ImagePath $iso | Get-Volume
            if ($volume.DriveLetter) {
                $letter = $volume.DriveLetter
                break
            }
            Start-Sleep -Seconds 1
        }
        if (-not $letter) { throw 'Windows mounted the disc image but did not assign a drive letter.' }
        $discRoot = Get-UTDiscRoot "${letter}:\"
        if (-not $discRoot) { throw 'The disc image did not contain a Maps folder.' }
        Copy-UTDiscContents -Disc $discRoot -Destination $Destination
    }
    finally {
        Dismount-DiskImage -ImagePath $iso | Out-Null
    }
    Install-UTBonusPack -Archive $bp4 -Destination $Destination
    Expand-UTCompressedMaps -Destination $Destination
    if (-not (Test-UTInstall $Destination)) {
        throw "The install finished but ucc.exe or the maps are missing in $Destination."
    }
}

function Install-UTFirewall {
    param([string]$UccPath)
    Read-UTConfFile -Path (Join-Path (Get-UTConfigDir) 'server.conf') -Target $script:ServerConf
    $port = [int](Get-UTServerValue 'port' '7777')
    $ports = @($port, ($port + 1), ($port + 2), ($port + 1000))
    $udpName = 'UT99 TDM server (UDP)'
    Get-NetFirewallRule -DisplayName $udpName -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    New-NetFirewallRule -DisplayName $udpName -Direction Inbound -Program $UccPath -Protocol UDP -LocalPort $ports -Action Allow -Profile Any | Out-Null
    $tcpName = 'UT99 TDM web admin (LAN TCP)'
    Get-NetFirewallRule -DisplayName $tcpName -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    if (Test-UTTrue (Get-UTServerValue 'web_admin' 'false')) {
        $webPort = [int](Get-UTServerValue 'web_admin_port' '8080')
        New-NetFirewallRule -DisplayName $tcpName -Direction Inbound -Program $UccPath -Protocol TCP -LocalPort $webPort -RemoteAddress @('LocalSubnet', '127.0.0.0/8', '::1') -Action Allow -Profile Any | Out-Null
        Write-UTLog "Firewall allows TCP $webPort only from the local subnet, and only for ucc.exe."
    }
    Write-UTLog "Firewall allows UDP $($ports -join ', ') for $UccPath only."
}

function Install-UTShortcut {
    param(
        [string]$Name,
        [string]$ScriptName,
        [string]$IconPath
    )
    $desktop = Split-Path -Parent $PSScriptRoot
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut((Join-Path $desktop "$Name.lnk"))
    $shortcut.TargetPath = 'powershell.exe'
    $shortcut.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $PSScriptRoot $ScriptName)`""
    $shortcut.WorkingDirectory = $PSScriptRoot
    $shortcut.WindowStyle = 1
    $shortcut.Description = $Name
    if ($IconPath -and (Test-Path -LiteralPath $IconPath)) {
        $shortcut.IconLocation = "$IconPath,0"
    }
    $shortcut.Save()
}

if (-not (Get-Command curl.exe -ErrorAction SilentlyContinue)) {
    throw 'curl.exe is required. It is included with Windows 10 and later.'
}

if ($InstallPath) {
    if (Test-UTInstall $InstallPath) {
        $destination = $InstallPath
        Write-UTLog "Using existing install: $destination"
        Install-UTStablePatch -Destination $destination
    }
    else {
        Confirm-UTTerms
        $destination = $InstallPath
        Write-UTLog "Installing Unreal Tournament GOTY into $destination"
        Install-UTFresh -Destination $destination
    }
}
else {
    $existing = Find-UTExisting
    if ($existing) {
        $destination = $existing
        Write-UTLog "Using existing install: $destination"
        Install-UTStablePatch -Destination $destination
    }
    else {
        Confirm-UTTerms
        $typed = Read-Host 'No UT99 install found. Press Enter to download it to C:\UnrealTournament, or paste an existing folder'
        if ($typed) { $destination = $typed } else { $destination = 'C:\UnrealTournament' }
        if (Test-UTInstall $destination) {
            Write-UTLog "Using existing install: $destination"
            Install-UTStablePatch -Destination $destination
        }
        else {
            Write-UTLog "Installing Unreal Tournament GOTY into $destination"
            Install-UTFresh -Destination $destination
        }
    }
}

$configDir = Get-UTConfigDir
$envFile = Join-Path $configDir 'local.env'
if (Test-Path -LiteralPath $envFile) {
    Read-UTConfFile -Path $envFile -Target $script:LocalConf
}
$script:LocalConf['UT_INSTALL'] = $destination
Initialize-UTPasswords -Path $envFile
$script:LocalConf['UT_INSTALL'] = $destination
Write-UTLocalEnv -Path $envFile

Read-UTConfFile -Path (Join-Path $configDir 'server.conf') -Target $script:ServerConf
$ucc = Join-Path $destination 'System\ucc.exe'
$sys = Split-Path -Parent $ucc
Write-UTRenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient' | Out-Null
Install-UTFirewall -UccPath $ucc

$client = Join-Path $destination 'System\UnrealTournament.exe'
$icon = $ucc
if (Test-Path -LiteralPath $client) { $icon = $client }
Install-UTShortcut -Name 'UT99 TDM Server' -ScriptName 'start-server.ps1' -IconPath $icon
Install-UTShortcut -Name 'Stop UT99 TDM' -ScriptName 'stop-server.ps1' -IconPath $icon
Install-UTShortcut -Name 'Join UT99 TDM' -ScriptName 'join-server.ps1' -IconPath $icon

if ($ShowPasswords -or (Get-UTLocalValue 'PASSWORDS_SHOWN') -ne '1') {
    Write-UTPasswordBanner -Where $envFile
    $script:LocalConf['PASSWORDS_SHOWN'] = '1'
    Write-UTLocalEnv -Path $envFile
}

Write-Host @"

Project-folder shortcuts:
  UT99 TDM Server   starts the dedicated server. Leave that window open.
  Stop UT99 TDM     stops it. Closing the server window also stops it.
  Join UT99 TDM     starts the game and joins this PC.

Game folder: $destination
Settings:    $(Join-Path $configDir 'server.conf')
Log:         $script:UTSetupLog
"@
}
catch {
    Write-UTSetupFailure $_
    exit 1
}
finally {
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
}
