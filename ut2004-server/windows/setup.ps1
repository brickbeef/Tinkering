# Download UT2004 ECE when needed, apply the current OldUnreal patch,
# open the firewall for UCC.exe, and put start / stop / join shortcuts in the project folder.
[CmdletBinding()]
param(
    [string]$InstallPath,
    [switch]$AcceptTos,
    [switch]$ShowPasswords
)

Set-StrictMode -Version 3.0
$ErrorActionPreference = 'Stop'

$script:U4SetupLog = Join-Path $env:LOCALAPPDATA 'ut2004-server\setup.log'
$logDir = Split-Path -Parent $script:U4SetupLog
if (-not (Test-Path -LiteralPath $logDir)) {
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
}
try { Start-Transcript -Path $script:U4SetupLog -Append | Out-Null } catch {
    Write-Host "Could not write the setup log: $script:U4SetupLog"
}

function Write-U4SetupFailure {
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
    Write-Host "Log: $script:U4SetupLog"
}

try {
Unblock-File -LiteralPath (Join-Path $PSScriptRoot 'lib\Common.ps1') -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue
. (Join-Path $PSScriptRoot 'lib\Common.ps1')

function Test-U4Admin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-U4Admin)) {
    Write-U4Log 'Setup needs Administrator so it can add a firewall rule.'
    $cmdArgs = New-Object System.Collections.Generic.List[string]
    if ($InstallPath) { $cmdArgs.Add("-InstallPath `"$InstallPath`"") }
    if ($AcceptTos) { $cmdArgs.Add('-AcceptTos') }
    if ($ShowPasswords) { $cmdArgs.Add('-ShowPasswords') }
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
    $argLine = $cmdArgs -join ' '
    if ($argLine) {
        $elevated = Start-Process -FilePath (Join-Path $PSScriptRoot 'setup.cmd') -ArgumentList $argLine -Verb RunAs -Wait -PassThru
    }
    else {
        $elevated = Start-Process -FilePath (Join-Path $PSScriptRoot 'setup.cmd') -Verb RunAs -Wait -PassThru
    }
    if (-not $elevated) { exit 1 }
    exit $elevated.ExitCode
}

function Confirm-U4Terms {
    Write-Host @'

The Epic Games Terms of Service apply to Unreal Tournament 2004:
https://legal.epicgames.com/en-US/epicgames/tos

This setup downloads the ECE disc image from OldUnreal
(https://files.oldunreal.net/UT2004.ISO and the files2/files3 mirrors).
archive.org is only a fallback for the redump zip of that same disc.

The official Windows installer UT2004.exe is an NSIS downloader. It has no
documented silent flags that skip the graphical pages, so this setup does
not run it. It downloads the same disc, unpacks the InstallShield files,
and applies the OldUnreal patch.

'@
    if ($AcceptTos) { return }
    if ([Console]::IsInputRedirected) {
        throw 'Re-run with -AcceptTos to confirm the Epic Games Terms of Service.'
    }
    $answer = Read-Host 'Type YES to accept the Epic terms and install UT2004'
    if ($answer -ne 'YES') { throw 'Installation cancelled.' }
}

function Get-U4FreeBytes {
    param([string]$Path)
    $root = [System.IO.Path]::GetPathRoot($Path)
    $drive = Get-PSDrive -Name ($root.TrimEnd('\').TrimEnd(':')) -ErrorAction SilentlyContinue
    if ($drive) { return [int64]$drive.Free }
    return 0
}

function Copy-U4Tree {
    param(
        [string]$Source,
        [string]$Destination
    )
    if (-not (Test-Path -LiteralPath $Source)) { return }
    if (-not (Test-Path -LiteralPath $Destination)) {
        New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    }
    & robocopy.exe $Source $Destination /E /NFL /NDL /NJH /NJS /NC /NS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) {
        throw "Could not copy $Source (robocopy exit $LASTEXITCODE)."
    }
}

function Get-U4DiscRoot {
    param([string]$Base)
    if (Test-Path -LiteralPath (Join-Path $Base 'Disk1')) { return $Base }
    foreach ($dir in @(Get-ChildItem -LiteralPath $Base -Directory -ErrorAction SilentlyContinue)) {
        if (Test-Path -LiteralPath (Join-Path $dir.FullName 'Disk1')) {
            return $dir.FullName
        }
    }
    return $null
}

function Get-U4Unshield {
    $sevenZip = Get-U4SevenZip
    if (-not $sevenZip) {
        throw '7-Zip is required. Install it from https://www.7-zip.org and run setup again. Setup uses it to unpack the official installer tools and the disc image.'
    }
    $cache = Get-U4CacheDir
    $installer = Join-Path $cache $script:U4InstallerName
    Write-U4Log 'Downloading the official UT2004 installer so setup can use its unshield tool.'
    Get-U4VerifiedFile -Destination $installer -Size $script:U4InstallerSize -Sha256 $script:U4InstallerSha256 -Urls @($script:U4InstallerUrl)
    $stage = Join-Path $cache 'installer-tools'
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    & $sevenZip x -y "-o$stage" $installer 'Installer\tools\unshield.exe' 'Installer\tools\zlib.dll' | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "7-Zip could not extract unshield.exe from UT2004.exe (exit $LASTEXITCODE)." }
    $unshield = Join-Path $stage 'Installer\tools\unshield.exe'
    if (-not (Test-Path -LiteralPath $unshield)) {
        throw 'The official installer did not contain Installer\tools\unshield.exe.'
    }
    return $unshield
}

function Get-U4Iso {
    $cache = Get-U4CacheDir
    $iso = Join-Path $cache 'UT2004.ISO'
    if (Test-U4Download -Path $iso -Size $script:U4IsoSize -Sha256 $script:U4IsoSha256 -Md5 $script:U4IsoMd5) {
        Write-U4Log 'Using cached UT2004.ISO'
        return $iso
    }
    Write-U4Log 'Downloading the ECE disc image (about 2.8 GB). This is the slow part.'
    try {
        Get-U4VerifiedFile -Destination $iso -Size $script:U4IsoSize -Sha256 $script:U4IsoSha256 -Md5 $script:U4IsoMd5 -Urls $script:U4IsoUrls
        return $iso
    }
    catch {
        Write-U4Log 'OldUnreal file servers did not yield a matching disc. Trying the archive.org fallback.'
    }
    $zip = Join-Path $cache 'UT2004-ece.zip'
    Get-U4VerifiedFile -Destination $zip -Size $script:U4ArchiveZipSize -Sha256 $script:U4ArchiveZipSha256 -Urls @($script:U4ArchiveZipUrl)
    $sevenZip = Get-U4SevenZip
    if (-not $sevenZip) { throw '7-Zip is required to unpack the archive.org fallback zip.' }
    $extract = Join-Path $cache 'archive-iso'
    if (Test-Path -LiteralPath $extract) { Remove-Item -LiteralPath $extract -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $extract | Out-Null
    & $sevenZip x -y "-o$extract" $zip | Out-Null
    if ($LASTEXITCODE -ne 0) { throw '7-Zip could not unpack the archive.org zip.' }
    $found = Get-ChildItem -LiteralPath $extract -Filter '*.iso' -Recurse -File | Select-Object -First 1
    if (-not $found) { throw 'The archive.org zip did not contain an ISO.' }
    Copy-Item -LiteralPath $found.FullName -Destination $iso -Force
    if (-not (Test-U4Download -Path $iso -Size $script:U4IsoSize -Sha256 $script:U4IsoSha256 -Md5 $script:U4IsoMd5)) {
        throw 'The ISO inside the archive.org zip did not match the published checksum.'
    }
    return $iso
}

function Install-U4FromIso {
    param(
        [string]$Iso,
        [string]$Destination,
        [string]$Unshield
    )
    $cache = Get-U4CacheDir
    $stage = Join-Path $cache 'iso-stage'
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    Write-U4Log 'Unpacking the disc image.'
    Mount-DiskImage -ImagePath $Iso -PassThru | Out-Null
    try {
        $letter = $null
        for ($try = 0; $try -lt 20; $try++) {
            $volume = Get-DiskImage -ImagePath $Iso | Get-Volume
            if ($volume.DriveLetter) {
                $letter = $volume.DriveLetter
                break
            }
            Start-Sleep -Seconds 1
        }
        if (-not $letter) { throw 'Windows mounted the disc image but did not assign a drive letter.' }
        $discRoot = Get-U4DiscRoot "${letter}:\"
        if (-not $discRoot) { throw 'The disc image did not contain a Disk1 folder.' }
        $cabs = Join-Path $stage 'cabs'
        New-Item -ItemType Directory -Force -Path $cabs | Out-Null
        Get-ChildItem -LiteralPath $discRoot -Directory | ForEach-Object {
            Get-ChildItem -LiteralPath $_.FullName -File | Where-Object {
                $_.Extension -match '^\.(cab|hdr)$'
            } | ForEach-Object {
                Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $cabs $_.Name) -Force
            }
        }
        $data1 = Join-Path $cabs 'data1.cab'
        if (-not (Test-Path -LiteralPath $data1)) {
            $foundCab = Get-ChildItem -LiteralPath $cabs -Filter 'data1.cab' -File | Select-Object -First 1
            if (-not $foundCab) { throw 'The disc image did not contain data1.cab.' }
            $data1 = $foundCab.FullName
        }
        $data = Join-Path $stage 'data'
        New-Item -ItemType Directory -Force -Path $data | Out-Null
        Write-U4Log 'Unpacking the InstallShield files.'
        $data1Name = Split-Path -Leaf $data1
        Push-Location -LiteralPath (Split-Path -Parent $data1)
        try {
            & $Unshield -d $data x $data1Name
            $unshieldExit = $LASTEXITCODE
        }
        finally {
            Pop-Location
        }
        if ($unshieldExit -ne 0) { throw "unshield could not unpack $data1 (exit $unshieldExit)." }
        if (-not (Test-Path -LiteralPath $Destination)) {
            New-Item -ItemType Directory -Force -Path $Destination | Out-Null
        }
        $mapping = @{
            'All_Animations'                   = 'Animations'
            'All_Benchmark'                    = 'Benchmark'
            'All_ForceFeedback'                = 'ForceFeedback'
            'All_Help'                         = 'Help'
            'All_KarmaData'                    = 'KarmaData'
            'All_Maps'                         = 'Maps'
            'All_Music'                        = 'Music'
            'All_StaticMeshes'                 = 'StaticMeshes'
            'All_Textures'                     = 'Textures'
            'All_UT2004.EXE'                   = 'System'
            'All_Web'                          = 'Web'
            'English_Manual'                   = 'Manual'
            'English_Sounds_Speech_System_Help' = ''
            'US_License.int'                   = 'System'
        }
        foreach ($from in @($mapping.Keys)) {
            $src = Join-Path $data $from
            if (-not (Test-Path -LiteralPath $src)) { continue }
            $toName = [string]$mapping[$from]
            if ($toName) { $dest = Join-Path $Destination $toName } else { $dest = $Destination }
            Copy-U4Tree -Source $src -Destination $dest
        }
    }
    finally {
        Dismount-DiskImage -ImagePath $Iso | Out-Null
        if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    }
}

function Install-U4Patch {
    param([string]$Destination)
    $patch = Get-U4StablePatch -OperatingSystem windows
    $markerPath = Get-U4PatchMarkerPath $Destination
    $current = ''
    if (Test-Path -LiteralPath $markerPath) {
        $current = (Get-Content -LiteralPath $markerPath -TotalCount 1).Trim()
    }
    if ($current -eq $patch.Tag) {
        Write-U4Log "Patch $($patch.Tag) is already installed."
        return
    }
    $cache = Get-U4CacheDir
    $archive = Join-Path $cache $patch.Name
    Write-U4Log "Downloading OldUnreal patch $($patch.Tag) ($($patch.Name))."
    Get-U4VerifiedFile -Destination $archive -Size $patch.Size -Sha256 $patch.Sha256 -Urls @($patch.Url)
    Write-U4Log "Unpacking $($patch.Name) onto $Destination"
    Expand-Archive -LiteralPath $archive -DestinationPath $Destination -Force
    Set-Content -LiteralPath $markerPath -Value $patch.Tag -Encoding ascii
    Write-U4Log "Installed OldUnreal patch $($patch.Tag)."
}

function Install-U4Fresh {
    param([string]$Destination)
    $free = Get-U4FreeBytes $Destination
    if ($free -gt 0 -and $free -lt 15GB) {
        throw "Need about 15 GB free. Found $free bytes."
    }
    $unshield = Get-U4Unshield
    $iso = Get-U4Iso
    Install-U4FromIso -Iso $iso -Destination $Destination -Unshield $unshield
    Install-U4Patch -Destination $Destination
    if (-not (Test-U4Install $Destination)) {
        throw "The install finished but UCC.exe or the maps are missing in $Destination."
    }
}

function Install-U4Firewall {
    param([string]$UccPath)
    Read-U4ConfFile -Path (Join-Path (Get-U4ConfigDir) 'server.conf') -Target $script:ServerConf
    $port = [int](Get-U4ServerValue 'port' '7777')
    $ports = @($port, ($port + 1), ($port + 10), 10777)
    $udpName = 'UT2004 server (UDP)'
    Get-NetFirewallRule -DisplayName $udpName -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    New-NetFirewallRule -DisplayName $udpName -Direction Inbound -Program $UccPath -Protocol UDP -LocalPort $ports -Action Allow -Profile Any | Out-Null
    $tcpName = 'UT2004 web admin (LAN TCP)'
    Get-NetFirewallRule -DisplayName $tcpName -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    if (Test-U4True (Get-U4ServerValue 'web_admin' 'false')) {
        $webPort = [int](Get-U4ServerValue 'web_admin_port' '8080')
        New-NetFirewallRule -DisplayName $tcpName -Direction Inbound -Program $UccPath -Protocol TCP -LocalPort $webPort -RemoteAddress @('LocalSubnet', '127.0.0.0/8', '::1') -Action Allow -Profile Any | Out-Null
        Write-U4Log "Firewall allows TCP $webPort only from the local subnet, and only for UCC.exe."
    }
    Write-U4Log "Firewall allows UDP $($ports -join ', ') for $UccPath only."
}

function Install-U4Shortcut {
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
    $arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $PSScriptRoot $ScriptName)`""
    if ($ExtraArgs) { $arguments = "$arguments $ExtraArgs" }
    $shortcut.Arguments = $arguments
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
    $destination = [System.IO.Path]::GetFullPath($InstallPath)
}
else {
    $destination = Get-U4DefaultGameDir
}

if (Test-U4Install $destination) {
    Write-U4Log "Using existing install: $destination"
    Install-U4Patch -Destination $destination
}
else {
    if ((Test-Path -LiteralPath $destination) -and -not $InstallPath) {
        $existing = @(Get-ChildItem -LiteralPath $destination -Force -ErrorAction SilentlyContinue)
        if ($existing.Count -gt 0 -and -not (Test-U4Install $destination)) {
            throw "$destination is not empty and is not a UT2004 install."
        }
    }
    Confirm-U4Terms
    Write-U4Log "Installing Unreal Tournament 2004 into $destination"
    Install-U4Fresh -Destination $destination
}

$configDir = Get-U4ConfigDir
$envFile = Join-Path $configDir 'local.env'
if (Test-Path -LiteralPath $envFile) {
    Read-U4ConfFile -Path $envFile -Target $script:LocalConf
}
$script:LocalConf['UT_INSTALL'] = $destination
Initialize-U4Passwords -Path $envFile
$script:LocalConf['UT_INSTALL'] = $destination
Write-U4LocalEnv -Path $envFile

Read-U4ConfFile -Path (Join-Path $configDir 'server.conf') -Target $script:ServerConf
$ucc = Get-U4WindowsServer $destination
$sys = Split-Path -Parent $ucc
Install-U4SmarterBots -SystemDir $sys
Write-U4RenderedFiles -SystemDir $sys -Viewport 'WinDrv.WindowsClient' | Out-Null
Enable-U4ClientVoice -SystemDir $sys
Install-U4Firewall -UccPath $ucc

$client = Get-U4WindowsClient $destination
$icon = $ucc
if ($client) { $icon = $client }
Install-U4Shortcut -Name 'UT2004 Server' -ScriptName 'start-server.ps1' -IconPath $icon
Install-U4Shortcut -Name 'Stop UT2004' -ScriptName 'stop-server.ps1' -IconPath $icon
Install-U4Shortcut -Name 'Join UT2004' -ScriptName 'join-server.ps1' -IconPath $icon
Install-U4Shortcut -Name 'UT2004 Space Hulk Invasion' -ScriptName 'start-server.ps1' -IconPath $icon -ExtraArgs '-Preset space-hulk-invasion'
Install-U4Shortcut -Name 'UT2004 Space Hulk Assault' -ScriptName 'start-server.ps1' -IconPath $icon -ExtraArgs '-Preset space-hulk-assault'

if ($ShowPasswords -or (Get-U4LocalValue 'PASSWORDS_SHOWN') -ne '1') {
    Write-U4PasswordBanner -Where $envFile
    $script:LocalConf['PASSWORDS_SHOWN'] = '1'
    Write-U4LocalEnv -Path $envFile
}

Write-Host @"

Project-folder shortcuts:
  UT2004 Server                 starts the dedicated server. Leave that window open.
  UT2004 Space Hulk Invasion    starts the Space Hulk Invasion preset.
  UT2004 Space Hulk Assault     starts the Space Hulk Assault preset.
  Stop UT2004                   stops it. Closing the server window also stops it.
  Join UT2004                   starts the game and joins this PC.

Game folder: $destination
Settings:    $(Join-Path $configDir 'server.conf')
Log:         $script:U4SetupLog
"@
}
catch {
    Write-U4SetupFailure $_
    exit 1
}
finally {
    try { Stop-Transcript | Out-Null } catch { Write-Verbose $_.Exception.Message }
}
